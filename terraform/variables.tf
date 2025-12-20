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
  default     = "../backend/lambda/lambda.zip"
}

variable "lambda_function_name" {
  type        = string
  description = "Nombre de la funci▋ Lambda de Lex backend"
  default     = "lex-enterprise-backend"
}

variable "intent_suffix" {
  type        = string
  description = "Sufijo opcional para nombres de intents (ej. _v1 o timestamp). Si vacio, se genera uno con timestamp()"
  default     = ""
}
