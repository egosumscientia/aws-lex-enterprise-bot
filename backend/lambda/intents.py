from services import OrderService, TicketService


def route_intent(event):
    intent_name = event["sessionState"]["intent"]["name"]

    if intent_name == "CreateOrder":
        return OrderService.create(event)

    if intent_name == "CheckStatus":
        return OrderService.status(event)

    if intent_name == "CreateTicket":
        return TicketService.create(event)

    return fallback()
