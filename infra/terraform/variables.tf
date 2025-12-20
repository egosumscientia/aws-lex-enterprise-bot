variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "metrics_namespace" {
  type        = string
  description = "Namespace para CloudWatch Embedded Metrics"
  default     = "LexBot"
}

variable "lambda_package" {
  type        = string
  description = "Ruta al paquete ZIP de la Lambda"
  default     = "../../backend/lambda/lambda.zip"
}

variable "lambda_function_name" {
  type        = string
  description = "Nombre de la función Lambda de Lex backend"
  default     = "lex-enterprise-backend"
}

variable "enable_slot_priority" {
  type    = bool
  default = false
}
