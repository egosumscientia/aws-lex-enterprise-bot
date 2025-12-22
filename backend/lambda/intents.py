import logging
import re
import uuid

from metrics import conversation_context, log_metric
from services import MissingSlotsError, OrderService

logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


def route_intent(event):
    safe_event = event if isinstance(event, dict) else {}
    session_state = safe_event.get(
        "sessionState") if isinstance(safe_event, dict) else {}
    if not isinstance(session_state, dict):
        session_state = {}
    intent = session_state.get("intent") or {}
    if not isinstance(intent, dict):
        intent = {}

    intent_name_value = intent.get("name")
    if not intent_name_value or not isinstance(intent_name_value, str):
        return simple_message(safe_event, "No pude determinar tu solicitud.", fulfillment_state="Failed")

    try:
        if intent_matches(intent_name_value, "CreateOrder"):
            return handle_create_order(safe_event)

        if intent_matches(intent_name_value, "CheckOrderStatus"):
            return handle_check_order_status(safe_event)

        if intent_matches(intent_name_value, "CreateTicket"):
            return handle_create_ticket(safe_event)

        if intent_matches(intent_name_value, "HumanEscalation"):
            return handle_human_escalation(safe_event)

        return simple_message(safe_event, "No comprendi tu solicitud. Puedes reformularla?", fulfillment_state="Failed")
    except Exception as exc:  # pragma: no cover - seguridad adicional en runtime
        ctx = conversation_context(safe_event)
        logger.exception("route_intent_failed", extra={
                         "error": str(exc), **ctx})
        log_metric(intent_name(safe_event), "Failures")
        return simple_message(safe_event, "No pudimos procesar tu solicitud.", fulfillment_state="Failed")


def handle_create_order(event):
    try:
        order = OrderService.create(event)
        if order.get("status") == "ESCALATE":
            ctx = conversation_context(event)
            logger.info(
                "order_escalated",
                extra={"order_id": order["order_id"],
                       "priority": order.get("priority"), **ctx},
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
        logger.exception("create_order_failed", extra={
                         "error": str(exc), **ctx})
        log_metric(intent_name(event), "Failures")
        return simple_message(event, f"No pudimos crear el pedido: {exc}", fulfillment_state="Failed")


def handle_check_order_status(event):
    session_state = event.get(
        "sessionState") if isinstance(event, dict) else {}
    if not isinstance(session_state, dict):
        session_state = {}
    intent = session_state.get("intent") or {}
    if not isinstance(intent, dict):
        intent = {}
    slots = intent.get("slots") or {}
    intent_state = intent.get("state")
    invocation_source = event.get("invocationSource")

    order_id = slot_value(slots, "order_id") or slot_value(slots, "orderId")

    if not order_id:
        return elicit_slot(
            event,
            "order_id",
            "Necesito el número de pedido para consultarlo.",
        )

    if invocation_source == "DialogCodeHook" and intent_state not in ("ReadyForFulfillment", "FulfillmentInProgress"):
        return {
            "sessionState": {
                "sessionAttributes": session_state.get("sessionAttributes", {}),
                "originatingRequestId": session_state.get("originatingRequestId"),
                "intent": {**intent, "state": "ReadyForFulfillment", "slots": slots},
                "dialogAction": {"type": "Delegate"},
            }
        }

    order = OrderService.get_status(order_id)
    if not order:
        return simple_message(event, f"No encontré el pedido {order_id}.", fulfillment_state="Failed")

    # Retorno correcto para Lex V2
    return {
        "sessionState": {
            "sessionAttributes": session_state.get("sessionAttributes", {}),
            "originatingRequestId": session_state.get("originatingRequestId"),
            "intent": {**intent, "state": "Fulfilled", "slots": slots},
            "dialogAction": {"type": "Close"},
        },
        "messages": [
            {
                "contentType": "PlainText",
                "content": f"El pedido {order_id} está en estado {order.get('status', 'desconocido')}."
            }
        ],
    }


def slot_value(slots, name):
    slot = slots.get(name) if isinstance(slots, dict) else None
    if not slot:
        return None

    value = slot.get("value") if isinstance(slot, dict) else {}
    if not isinstance(value, dict):
        value = {}
    return value.get("interpretedValue") or value.get("originalValue")


def simple_message(event, content, fulfillment_state="Fulfilled"):
    session_state = event.get(
        "sessionState") if isinstance(event, dict) else {}
    if not isinstance(session_state, dict):
        session_state = {}
    intent = session_state.get("intent") or {}
    if not isinstance(intent, dict):
        intent = {}
    intent_payload = {**intent, "state": fulfillment_state}
    if not intent_payload.get("name"):
        intent_payload["name"] = intent_name(event)

    return {
        "sessionState": {
            "sessionAttributes": session_state.get("sessionAttributes", {}),
            "originatingRequestId": session_state.get("originatingRequestId"),
            "intent": intent_payload,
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
    session_state = event.get(
        "sessionState") if isinstance(event, dict) else {}
    if not isinstance(session_state, dict):
        session_state = {}
    intent = session_state.get("intent") or {}
    if not isinstance(intent, dict):
        intent = {}
    intent_payload = {**intent, "state": "InProgress"}
    if not intent_payload.get("name"):
        intent_payload["name"] = intent_name(event)

    return {
        "sessionState": {
            "sessionAttributes": session_state.get("sessionAttributes", {}),
            "originatingRequestId": session_state.get("originatingRequestId"),
            "intent": intent_payload,
            "dialogAction": {"type": "ElicitSlot", "slotToElicit": slot_to_elicit},
        },
        "messages": [{"contentType": "PlainText", "content": prompt}],
    }


def intent_name(event):
    session_state = event.get(
        "sessionState") if isinstance(event, dict) else {}
    if not isinstance(session_state, dict):
        session_state = {}
    intent = session_state.get("intent") or {}
    if not isinstance(intent, dict):
        intent = {}
    return intent.get("name", "UnknownIntent")


def intent_matches(intent_name, base_name):
    pattern = rf"^{re.escape(base_name)}([_-].+)?$"
    return re.match(pattern, intent_name) is not None
