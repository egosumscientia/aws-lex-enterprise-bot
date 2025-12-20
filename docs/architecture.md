## Arquitectura General

- Amazon Lex V2 como interfaz conversacional
- AWS Lambda como backend serverless
- DynamoDB para persistencia de pedidos y reclamos
- IAM con principio de mínimo privilegio
- CloudWatch Logs y métricas personalizadas

## Flujo Principal

Usuario → Lex V2 → Lambda → Servicios → Repositorio → DynamoDB

## Diseño Conversacional – Lex V2

### Intents Principales

1. CreateOrder
2. CheckOrderStatus
3. CreateTicket
4. HumanEscalation

### Intent: CreateOrder

**Objetivo:**  
Permitir al usuario registrar un pedido técnico.

**Utterances:**
- Quiero crear un pedido
- Necesito un servicio técnico
- Registrar un pedido

**Slots:**
- service_type (Custom, requerido)
- priority (Custom, opcional)
- location (AMAZON.City, requerido)
- description (FreeFormText, opcional)

**Reglas:**
- Si priority = crítica → escalar
- Si faltan datos → repreguntar
