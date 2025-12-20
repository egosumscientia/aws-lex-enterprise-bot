def route_intent(event):
    intent_name = event["sessionState"]["intent"]["name"]

    if intent_name == "CreateOrder":
        return {"status": "CreateOrder called"}

    if intent_name == "CheckOrderStatus":
        return {"status": "CheckOrderStatus called"}

    if intent_name == "CreateTicket":
        return {"status": "CreateTicket called"}

    if intent_name == "HumanEscalation":
        return {"status": "HumanEscalation called"}

    return {"status": "Fallback"}
