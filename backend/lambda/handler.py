from intents import route_intent


def lambda_handler(event, context):
    """
    Entry point para AWS Lex V2
    """
    return route_intent(event)
