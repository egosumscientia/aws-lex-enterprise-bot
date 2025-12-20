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
