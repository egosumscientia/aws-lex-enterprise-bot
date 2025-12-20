import boto3

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("orders")


class OrderRepository:

    @staticmethod
    def save(order):
        table.put_item(Item=order)
