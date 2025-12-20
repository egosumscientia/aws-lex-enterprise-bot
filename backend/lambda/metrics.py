import json
import os
import time
from typing import Dict, List, Optional


METRICS_NAMESPACE = os.getenv("METRICS_NAMESPACE", "LexBot")


def log_metric(intent: str, metric_name: str, value: float = 1.0, namespace: Optional[str] = None, dimensions: Optional[List[str]] = None, context: Optional[Dict[str, str]] = None):
    """
    Emite una mÉtrica en formato Embedded Metrics (EMF) para CloudWatch.
    No requiere dependencias adicionales.
    """
    dim = dimensions or ["Intent"]
    ctx = context or {}
    metric_namespace = namespace or METRICS_NAMESPACE
    payload = {
        "_aws": {
            "Timestamp": int(time.time() * 1000),
            "CloudWatchMetrics": [
                {
                    "Namespace": metric_namespace,
                    "Dimensions": [dim],
                    "Metrics": [{"Name": metric_name, "Unit": "Count"}],
                }
            ],
        },
        "Intent": intent,
        metric_name: value,
        **ctx,
    }
    print(json.dumps(payload))


def conversation_context(event: Dict) -> Dict[str, str]:
    session_state = event.get("sessionState", {})
    intent = session_state.get("intent", {})
    return {
        "conversation_id": session_state.get("sessionId") or event.get("sessionId"),
        "request_id": session_state.get("originatingRequestId"),
        "intent_name": intent.get("name"),
        "locale": session_state.get("localeId") or event.get("localeId"),
    }
