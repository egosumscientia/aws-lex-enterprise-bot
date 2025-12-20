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

from services import MissingSlotsError, OrderService, extract_order_data  # noqa: E402


class TestServices(unittest.TestCase):
    def test_extract_order_data_missing_required_slots(self):
        event = {
            "sessionState": {
                "intent": {
                    "name": "CreateOrder",
                    "slots": {
                        # service_type falta
                        "location": {"value": {"interpretedValue": "Madrid"}},
                    },
                },
                "sessionAttributes": {"customer_id": "cust-123"},
            }
        }

        with self.assertRaises(MissingSlotsError) as ctx:
            extract_order_data(event)

        self.assertIn("tipo de servicio", str(ctx.exception))

    @patch("services.OrderRepository.save")
    def test_create_escalates_on_critical_priority(self, mock_save):
        event = {
            "sessionState": {
                "intent": {
                    "name": "CreateOrder",
                    "slots": {
                        "service_type": {"value": {"interpretedValue": "mantenimiento"}},
                        "location": {"value": {"interpretedValue": "Bogota"}},
                        "priority": {"value": {"interpretedValue": "critica"}},
                    },
                },
                "sessionAttributes": {"customer_id": "cust-001"},
            }
        }

        order = OrderService.create(event)

        mock_save.assert_called_once()
        self.assertEqual(order["status"], "ESCALATE")
        self.assertEqual(order["escalation_reason"], "priority_critical")
        self.assertEqual(order["priority"], "critica")
        self.assertIn("order_id", order)

    @patch("services.OrderRepository.save")
    def test_create_normal_priority(self, mock_save):
        event = {
            "sessionState": {
                "intent": {
                    "name": "CreateOrder",
                    "slots": {
                        "service_type": {"value": {"interpretedValue": "inspeccion"}},
                        "location": {"value": {"interpretedValue": "Lima"}},
                        "priority": {"value": {"interpretedValue": "media"}},
                    },
                },
                "sessionAttributes": {"customer_id": "cust-010"},
            }
        }

        order = OrderService.create(event)

        mock_save.assert_called_once()
        self.assertEqual(order["status"], "CREATED")
        self.assertNotIn("escalation_reason", order)


if __name__ == "__main__":
    unittest.main()
