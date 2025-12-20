import logging
import re
import uuid

from metrics import conversation_context, log_metric
from services import MissingSlotsError, OrderService

logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


def route_intent(event):
    intent_name = event["sessionState"]["intent"]["name"]

    if intent_matches(intent_name, "CreateOrder"):
        return handle_create_order(event)

    if intent_matches(intent_name, "CheckOrderStatus"):
        return handle_check_order_status(event)

    if intent_matches(intent_name, "CreateTicket"):
        return handle_create_ticket(event)

    if intent_matches(intent_name, "HumanEscalation"):
        return handle_human_escalation(event)

    return simple_message(event, "No comprendi tu solicitud. Puedes reformularla?")


def handle_create_order(event):
    try:
        order = OrderService.create(event)
        if order.get("status") == "ESCALATE":
            ctx = conversation_context(event)
            logger.info(
                "order_escalated",
                extra={"order_id": order["order_id"], "priority": order.get("priority"), **ctx},
            )
            log_metric(intent_name(event), "Escalations")
            return simple_message(
                event,
                f"Pedido {order['order_id']} marcado como prioridad critica. Escalaremos a un agente humano.",
                fulfillment_state="Fulfilled",
            )
        return simple_message(
            event,
            f"Pedido {order['order_id']} creado correctamente con prioridad {order.get('priority', 'no indicada')}.",
        )
    except MissingSlotsError as exc:
        log_metric(intent_name(event), "MissingSlots")
        missing_slot = exc.slots[0]
        return elicit_slot(
            event,
            missing_slot,
            prompt=str(exc),
        )
    except Exception as exc:  # pragma: no cover - placeholder para logging
        ctx = conversation_context(event)
        logger.exception("create_order_failed", extra={"error": str(exc), **ctx})
        log_metric(intent_name(event), "Failures")
        return simple_message(event, f"No pudimos crear el pedido: {exc}", fulfillment_state="Failed")


def handle_check_order_status(event):
    slots = event["sessionState"]["intent"].get("slots") or {}
    order_id = slot_value(slots, "order_id") or slot_value(slots, "orderId")

    if not order_id:
        return simple_message(event, "Necesito el numero de pedido para consultarlo.", fulfillment_state="Failed")

    order = OrderService.get_status(order_id)
    if not order:
        return simple_message(event, f"No encontre el pedido {order_id}.", fulfillment_state="Failed")

    return simple_message(
        event,
        f"El pedido {order_id} esta en estado {order.get('status', 'desconocido')}.",
    )


def slot_value(slots, name):
    slot = slots.get(name) if slots else None
    if not slot:
        return None

    value = slot.get("value") or {}
    return value.get("interpretedValue") or value.get("originalValue")


def simple_message(event, content, fulfillment_state="Fulfilled"):
    session_state = event.get("sessionState", {})
    intent = session_state.get("intent", {})

    return {
        "sessionState": {
            "sessionAttributes": session_state.get("sessionAttributes", {}),
            "originatingRequestId": session_state.get("originatingRequestId"),
            "intent": {**intent, "state": fulfillment_state},
            "dialogAction": {"type": "Close"},
        },
        "messages": [{"contentType": "PlainText", "content": content}],
    }


def handle_create_ticket(event):
    ticket_id = str(uuid.uuid4())
    ctx = conversation_context(event)
    logger.info("ticket_created", extra={"ticket_id": ticket_id, **ctx})
    log_metric(intent_name(event), "TicketsCreated")

    return simple_message(
        event,
        f"Ticket {ticket_id} creado. Un agente revisara tu caso.",
        fulfillment_state="Fulfilled",
    )


def handle_human_escalation(event):
    ctx = conversation_context(event)
    logger.info("human_escalation", extra=ctx)
    log_metric(intent_name(event), "HumanEscalations")
    return simple_message(
        event,
        "Derivaremos tu conversacion a un agente humano. Mantente atento.",
        fulfillment_state="Fulfilled",
    )


def elicit_slot(event, slot_to_elicit, prompt):
    session_state = event.get("sessionState", {})
    intent = session_state.get("intent", {})

    return {
        "sessionState": {
            "sessionAttributes": session_state.get("sessionAttributes", {}),
            "originatingRequestId": session_state.get("originatingRequestId"),
            "intent": {**intent, "state": "InProgress"},
            "dialogAction": {"type": "ElicitSlot", "slotToElicit": slot_to_elicit},
        },
        "messages": [{"contentType": "PlainText", "content": prompt}],
    }


def intent_name(event):
    return event.get("sessionState", {}).get("intent", {}).get("name", "UnknownIntent")


def intent_matches(intent_name, base_name):
    pattern = rf"^{re.escape(base_name)}([_-].+)?$"
    return re.match(pattern, intent_name) is not None
