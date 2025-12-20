output "lambda_arn" {
  description = "ARN de la funcion Lambda que atiende Lex"
  value       = aws_lambda_function.lex_backend.arn
}

output "dynamodb_table_name" {
  description = "Nombre de la tabla DynamoDB para pedidos"
  value       = aws_dynamodb_table.orders.name
}

output "dynamodb_table_arn" {
  description = "ARN de la tabla DynamoDB para pedidos"
  value       = aws_dynamodb_table.orders.arn
}

output "metrics_namespace" {
  description = "Namespace usado para CloudWatch Embedded Metrics"
  value       = var.metrics_namespace
}

output "lex_bot_id" {
  description = "ID del bot de Lex V2"
  value       = aws_lexv2models_bot.lex_bot.id
}

output "slot_id_create_order_service_type" {
  value = aws_lexv2models_slot.create_order_service_type.slot_id
}

output "slot_id_create_order_location" {
  value = aws_lexv2models_slot.create_order_location.slot_id
}

output "slot_id_create_order_priority" {
  value = aws_lexv2models_slot.create_order_priority.slot_id
}

output "slot_id_check_order_status_order_id" {
  value = aws_lexv2models_slot.check_order_status_order_id.slot_id
}

output "intent_name_create_order" {
  description = "Nombre del intent CreateOrder con sufijo/version"
  value       = local.intent_name_create_order
}

output "intent_name_check_order_status" {
  description = "Nombre del intent CheckOrderStatus con sufijo/version"
  value       = local.intent_name_check_order_status
}
