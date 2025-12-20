## Arquitectura General

- Amazon Lex V2 como interfaz conversacional
- AWS Lambda como backend serverless
- DynamoDB para persistencia de pedidos y reclamos
- IAM con principio de mínimo privilegio
- CloudWatch Logs y métricas personalizadas

## Flujo Principal

Usuario → Lex V2 → Lambda → Servicios → Repositorio → DynamoDB
