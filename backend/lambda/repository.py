import logging
import os

import boto3
from botocore.exceptions import ClientError

from metrics import log_metric

dynamodb = boto3.resource("dynamodb")
table_name = os.getenv("ORDERS_TABLE", "orders")
table = dynamodb.Table(table_name)
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)


class OrderRepository:
    @staticmethod
    def save(order):
        try:
            table.put_item(Item=order)
        except ClientError as exc:
            logger.error("Failed to save order", extra={"table": table_name, "error": str(exc)})
            log_metric("Repository", "Failures")
            raise

    @staticmethod
    def get(order_id):
        try:
            response = table.get_item(Key={"order_id": order_id})
        except ClientError as exc:
            logger.error("Failed to get order", extra={"table": table_name, "order_id": order_id, "error": str(exc)})
            log_metric("Repository", "Failures")
            raise

        return response.get("Item")
