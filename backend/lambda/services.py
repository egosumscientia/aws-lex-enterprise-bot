from repository import OrderRepository


class OrderService:

    @staticmethod
    def create(event):
        data = extract_order_data(event)
        OrderRepository.save(data)
        return success_response("Pedido creado correctamente")
