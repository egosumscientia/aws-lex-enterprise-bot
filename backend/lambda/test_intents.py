import os
import sys
import types
import unittest
from unittest.mock import patch

sys.path.append(os.path.dirname(__file__))


def _stub_aws_modules():
    fake_table = types.SimpleNamespace(
        put_item=lambda Item: None,
        get_item=lambda Key: {"Item": {"order_id": Key["order_id"], "status": "CREATED"}},
    )
    fake_dynamodb = types.SimpleNamespace(Table=lambda name: fake_table)
    sys.modules["boto3"] = types.SimpleNamespace(resource=lambda *_args, **_kwargs: fake_dynamodb)

    fake_botocore_exceptions = types.SimpleNamespace(ClientError=Exception)
    fake_botocore = types.SimpleNamespace(exceptions=fake_botocore_exceptions)
    sys.modules["botocore"] = fake_botocore
    sys.modules["botocore.exceptions"] = fake_botocore_exceptions


_stub_aws_modules()

from intents import handle_check_order_status, handle_create_order, route_intent  # noqa: E402
from intents import handle_create_ticket, handle_human_escalation  # noqa: E402


class TestIntents(unittest.TestCase):
    @patch("intents.OrderService.create")
    def test_handle_create_order_escalation_message(self, mock_create):
        mock_create.return_value = {"order_id": "123", "status": "ESCALATE", "priority": "critica"}
        event = {
            "sessionState": {
                "intent": {
                    "name": "CreateOrder",
                    "slots": {},
                },
                "sessionAttributes": {},
            }
        }

        response = handle_create_order(event)

        self.assertEqual(response["sessionState"]["intent"]["state"], "Fulfilled")
        self.assertIn("prioridad critica", response["messages"][0]["content"])

    @patch("intents.uuid.uuid4", return_value="abc-123")
    def test_handle_create_ticket_generates_id(self, _uuid):
        event = {"sessionState": {"intent": {"name": "CreateTicket"}}}
        response = handle_create_ticket(event)
        self.assertIn("abc-123", response["messages"][0]["content"])
        self.assertEqual(response["sessionState"]["intent"]["state"], "Fulfilled")

    def test_handle_human_escalation_message(self):
        event = {"sessionState": {"intent": {"name": "HumanEscalation"}}}
        response = handle_human_escalation(event)
        self.assertIn("agente humano", response["messages"][0]["content"])
        self.assertEqual(response["sessionState"]["intent"]["state"], "Fulfilled")

    @patch("intents.handle_create_order")
    def test_route_intent_accepts_suffix_for_create_order(self, mock_handle):
        event = {
            "sessionState": {
                "intent": {
                    "name": "CreateOrder_202401010101",
                    "slots": {},
                },
                "sessionAttributes": {},
            }
        }

        route_intent(event)

        mock_handle.assert_called_once_with(event)

    @patch("intents.handle_check_order_status")
    def test_route_intent_accepts_suffix_for_check_order_status(self, mock_handle):
        event = {
            "sessionState": {
                "intent": {
                    "name": "CheckOrderStatus_v1",
                    "slots": {},
                },
                "sessionAttributes": {},
            }
        }

        route_intent(event)

        mock_handle.assert_called_once_with(event)


if __name__ == "__main__":
    unittest.main()
