import logging

from intents import route_intent, simple_message

logger = logging.getLogger(__name__)


def lambda_handler(event, context):
    """
    Entry point para AWS Lex V2
    """
    safe_event = event if isinstance(event, dict) else {}
    try:
        return route_intent(safe_event)
    except Exception as exc:  # pragma: no cover - seguridad adicional en runtime
        logger.exception("lambda_handler_failure", extra={"error": str(exc)})
        return simple_message(
            safe_event,
            "No pudimos procesar tu solicitud en este momento.",
            fulfillment_state="Failed",
        )
