# AWS Lex Enterprise Conversational Architecture

## Descripción General
Este proyecto implementa una arquitectura conversacional de nivel enterprise utilizando AWS Lex V2 como interfaz de NLP, diseñada para demostrar criterios senior de arquitectura cloud, infraestructura como código, seguridad, observabilidad y separación clara de responsabilidades. No es un bot de demostración, sino un componente productivo orientado a casos reales de negocio, defendible en contextos de entrevista técnica o revisión arquitectónica.

## Objetivo
El objetivo principal es diseñar, desplegar y documentar una solución conversacional completa que permita gestionar pedidos, consultas de estado y reclamos técnicos, incorporando manejo de ambigüedad, validación avanzada de datos, escalamiento controlado y persistencia de información, todo desplegado mediante Terraform y siguiendo buenas prácticas de AWS.

## Caso de Uso
El bot representa el canal inicial de atención para una empresa de servicios industriales. Permite crear pedidos técnicos, consultar su estado, registrar reclamos y determinar automáticamente cuándo una interacción debe escalarse a un agente humano en función del tipo de solicitud, severidad o fallos reiterados en la conversación. El diseño prioriza claridad operativa y trazabilidad de cada interacción.

## Arquitectura
La solución utiliza Amazon Lex V2 como capa conversacional, integrándose con un backend serverless basado en AWS Lambda y expuesto mediante API Gateway. La lógica de negocio se desacopla de la capa de intents y se apoya en una capa de persistencia basada en DynamoDB, elegida por su baja latencia y escalabilidad horizontal. Todos los componentes se despliegan y versionan mediante Terraform, incluyendo IAM, logs, métricas y recursos de red necesarios.

## Diseño Conversacional
Lex V2 se configura con múltiples intents, slots complejos y contextos de sesión. Se implementa validación personalizada de entradas, control explícito de fallback y manejo de ambigüedad para evitar bucles conversacionales. El diseño prioriza flujos deterministas y auditables, evitando dependencias implícitas entre intents.

## Backend y Lógica de Negocio
El backend se implementa en Python, estructurado en capas bien definidas: manejo de intents, servicios de negocio, acceso a datos y modelos. Esta separación facilita pruebas, mantenimiento y evolución del sistema. La lógica contempla manejo de errores, control de timeouts y respuestas consistentes hacia Lex.

## Seguridad
La seguridad se implementa bajo el principio de mínimo privilegio utilizando IAM. Las credenciales y parámetros sensibles se gestionan mediante AWS Secrets Manager o Systems Manager Parameter Store. Los logs se diseñan para ser útiles operativamente sin exponer información sensible de los usuarios.

## Observabilidad
La solución incluye logging estructurado en CloudWatch, métricas personalizadas para intents fallidos, escalaciones y latencia del backend, así como alarmas básicas orientadas a operación. La observabilidad es tratada como un componente de primera clase del diseño, no como un añadido posterior.

## Infraestructura como Código
Toda la infraestructura se define en Terraform, permitiendo despliegues reproducibles, control de versiones y revisión clara de cambios. La estructura del código facilita la extensión futura hacia entornos múltiples o integración con pipelines CI/CD.

## Documentación y Enfoque Profesional
El repositorio incluye documentación arquitectónica, decisiones técnicas y trade-offs explícitos. El enfoque del proyecto es demostrar capacidad de diseño y razonamiento arquitectónico, no únicamente conocimiento de servicios AWS individuales. Está pensado para ser presentado públicamente como muestra de experiencia senior en arquitecturas cloud y serverless.

## Empaquetado y despliegue rápido
- Empaquetar Lambda: `pwsh scripts/build.ps1` (genera `backend/lambda/lambda.zip`)
- Desplegar infraestructura: `pwsh scripts/deploy.ps1`
- Destruir infraestructura: `pwsh scripts/destroy.ps1`

## Lex V2: alcance de Terraform y operaciones imperativas
AWS Lex V2 impone dependencias cruzadas entre intents, slots y prioridades que generan ciclos irresolubles en Terraform. Ademas, `build-bot-locale`, la creacion de versiones y la actualizacion de alias son acciones imperativas que no representan estado declarativo. Para mantener un despliegue estable:

- Terraform solo define el bot en DRAFT, intents y slots **sin** `slot_priorities`, junto con IAM, Lambda y DynamoDB.
- Terraform **no** construye locales, **no** crea versiones del bot y **no** actualiza alias.
- Las operaciones de lifecycle de Lex se ejecutan con scripts de PowerShell + AWS CLI en `scripts/lex-ops/`.
- Este enfoque de dos capas es un trade-off consciente: Terraform mantiene el baseline reproducible y auditable, mientras que los comandos imperativos resuelven los gaps del provider sin hacks de `depends_on` ni recreaciones de bot.

### Instrucciones de ejecucion (exactas)
Prerequisitos: AWS CLI autenticado (perfil o variables), permisos Lex V2, Lambda, IAM y DynamoDB. Opcional: `-Region` y `-Profile` si no usas el default.

1. Desplegar con Terraform (solo DRAFT, sin prioridades ni lifecycle imperativo):
   ```
   pwsh scripts/deploy.ps1
   ```

2. Construir el locale (idempotente; si ya esta Built no hace nada):
   ```
   pwsh scripts/lex-ops/build-bot-locale.ps1 -BotId <bot-id> [-LocaleId en_US] [-Region <region>] [-Profile <perfil>]
   ```

3. Crear version del bot (requiere locale Built):
   ```
   pwsh scripts/lex-ops/create-bot-version.ps1 -BotId <bot-id> [-LocaleId en_US] [-Description "Release note"] [-Region <region>] [-Profile <perfil>]
   ```

4. Actualizar alias a la version creada (por id o nombre):
   ```
   # Usando alias ID
   pwsh scripts/lex-ops/update-bot-alias.ps1 -BotId <bot-id> -BotAliasId <alias-id> -BotVersion <version> [-Region <region>] [-Profile <perfil>]

   # O resolviendo por nombre
   pwsh scripts/lex-ops/update-bot-alias.ps1 -BotId <bot-id> -BotAliasName <alias-name> -BotVersion <version> [-Region <region>] [-Profile <perfil>]
   ```

Orden recomendado: 1) deploy Terraform, 2) build locale, 3) create version, 4) update alias. No intentes manejar estos pasos via Terraform.
