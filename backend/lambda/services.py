import uuid
from typing import Any, Dict, Optional

from repository import OrderRepository

CRITICAL_PRIORITIES = {"critica", "crítica", "alta", "high", "critical"}
REQUIRED_SLOTS = ("service_type", "location")
FRIENDLY_SLOT_NAME = {"service_type": "tipo de servicio", "location": "ubicacion"}


class MissingSlotsError(ValueError):
    def __init__(self, slots: list[str]):
        super().__init__(format_missing_slots(slots))
        self.slots = slots


class OrderService:
    @staticmethod
    def create(event: Dict[str, Any]) -> Dict[str, Any]:
        data = extract_order_data(event)
        OrderRepository.save(data)
        return data

    @staticmethod
    def get_status(order_id: str) -> Optional[Dict[str, Any]]:
        return OrderRepository.get(order_id)


def extract_order_data(event: Dict[str, Any]) -> Dict[str, Any]:
    session_state = event.get("sessionState", {})
    intent = session_state.get("intent", {})
    slots = intent.get("slots") or {}

    def slot_value(name: str) -> Optional[str]:
        slot = slots.get(name) if slots else None
        if not slot:
            return None
        value = slot.get("value") or {}
        return value.get("interpretedValue") or value.get("originalValue")

    customer_id = session_state.get("sessionAttributes", {}).get("customer_id", "anonymous")

    missing_slots = [slot for slot in REQUIRED_SLOTS if not slot_value(slot)]
    if missing_slots:
        raise MissingSlotsError(missing_slots)

    priority_raw = slot_value("priority")
    priority_normalized = normalize_priority(priority_raw)

    status = "CREATED"
    escalation_reason = None
    if priority_normalized in CRITICAL_PRIORITIES:
        status = "ESCALATE"
        escalation_reason = "priority_critical"

    order = {
        "order_id": str(uuid.uuid4()),
        "customer_id": customer_id,
        "status": "CREATED",
        "service_type": slot_value("service_type"),
        "priority": priority_raw,
        "location": slot_value("location"),
        "description": slot_value("description"),
        "escalation_reason": escalation_reason,
    }

    order["status"] = status

    # Elimina campos vacios para no guardar atributos nulos en DynamoDB
    return {k: v for k, v in order.items() if v is not None}


def normalize_priority(priority: Optional[str]) -> Optional[str]:
    if not priority:
        return None
    return priority.strip().lower()


def format_missing_slots(slots: list[str]) -> str:
    friendly = [FRIENDLY_SLOT_NAME.get(slot, slot) for slot in slots]
    return f"Faltan datos obligatorios: {', '.join(friendly)}"
