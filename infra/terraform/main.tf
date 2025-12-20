resource "aws_dynamodb_table" "orders" {
  name         = "orders"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "order_id"

  attribute {
    name = "order_id"
    type = "S"
  }
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "lex-bot-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

data "aws_iam_policy_document" "lex_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lexv2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lex_role" {
  name               = "lex-bot-role"
  assume_role_policy = data.aws_iam_policy_document.lex_assume_role.json
}

data "aws_iam_policy_document" "lambda_logs_metrics" {
  statement {
    sid = "CloudWatchLogs"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = ["*"]
  }

  statement {
    sid       = "PutEmbeddedMetrics"
    actions   = ["cloudwatch:PutMetricData"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "cloudwatch:namespace"
      values   = [var.metrics_namespace]
    }
  }
}

resource "aws_iam_policy" "lambda_logs_metrics" {
  name   = "lex-bot-logs-metrics"
  policy = data.aws_iam_policy_document.lambda_logs_metrics.json
}

resource "aws_iam_role_policy_attachment" "lambda_logs_metrics_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_logs_metrics.arn
}

data "aws_iam_policy_document" "lambda_dynamodb" {
  statement {
    sid = "DynamoDBAccess"
    actions = [
      "dynamodb:PutItem",
      "dynamodb:GetItem",
      "dynamodb:UpdateItem",
      "dynamodb:Query",
      "dynamodb:DescribeTable"
    ]
    resources = [
      aws_dynamodb_table.orders.arn,
      "${aws_dynamodb_table.orders.arn}/index/*"
    ]
  }
}

resource "aws_iam_policy" "lambda_dynamodb" {
  name   = "lex-bot-dynamodb"
  policy = data.aws_iam_policy_document.lambda_dynamodb.json
}

resource "aws_iam_role_policy_attachment" "lambda_dynamodb_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_dynamodb.arn
}

resource "aws_lambda_function" "lex_backend" {
  function_name    = var.lambda_function_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = var.lambda_package
  source_code_hash = filebase64sha256(var.lambda_package)

  environment {
    variables = {
      ORDERS_TABLE      = aws_dynamodb_table.orders.name
      METRICS_NAMESPACE = var.metrics_namespace
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_logs_metrics_attach,
    aws_iam_role_policy_attachment.lambda_dynamodb_attach
  ]
}

resource "aws_lexv2models_bot" "lex_bot" {
  name                        = "lex-enterprise-bot"
  idle_session_ttl_in_seconds = 300
  role_arn                    = aws_iam_role.lex_role.arn
  data_privacy {
    child_directed = false
  }
  description = "Bot Lex V2 para pedidos/estados/escalaciones"
}

resource "aws_lexv2models_bot_locale" "lex_locale" {
  bot_id                           = aws_lexv2models_bot.lex_bot.id
  bot_version                      = "DRAFT"
  locale_id                        = "en_US"
  n_lu_intent_confidence_threshold = 0.40

  voice_settings {
    voice_id = "Joanna"
  }
}

locals {
  # Lex provider returns default prompt attempt specs; define them explicitly to avoid drift.
  lex_prompt_attempts_all = {
    Initial = {
      allow_audio_input     = true
      allow_dtmf_input      = true
      allow_interrupt       = true
      audio_start_timeout   = 4000
      audio_end_timeout     = 640
      audio_max_length_ms   = 15000
      dtmf_deletion_char    = "*"
      dtmf_end_char         = "#"
      dtmf_end_timeout_ms   = 5000
      dtmf_max_length       = 513
      text_start_timeout_ms = 30000
    }
    Retry1 = {
      allow_audio_input     = false
      allow_dtmf_input      = true
      allow_interrupt       = true
      audio_start_timeout   = 4000
      audio_end_timeout     = 640
      audio_max_length_ms   = 15000
      dtmf_deletion_char    = "*"
      dtmf_end_char         = "#"
      dtmf_end_timeout_ms   = 5000
      dtmf_max_length       = 513
      text_start_timeout_ms = 30000
    }
    Retry2 = {
      allow_audio_input     = false
      allow_dtmf_input      = true
      allow_interrupt       = true
      audio_start_timeout   = 4000
      audio_end_timeout     = 640
      audio_max_length_ms   = 15000
      dtmf_deletion_char    = "*"
      dtmf_end_char         = "#"
      dtmf_end_timeout_ms   = 5000
      dtmf_max_length       = 513
      text_start_timeout_ms = 30000
    }
    Retry3 = {
      allow_audio_input     = false
      allow_dtmf_input      = true
      allow_interrupt       = true
      audio_start_timeout   = 4000
      audio_end_timeout     = 640
      audio_max_length_ms   = 15000
      dtmf_deletion_char    = "*"
      dtmf_end_char         = "#"
      dtmf_end_timeout_ms   = 5000
      dtmf_max_length       = 513
      text_start_timeout_ms = 30000
    }
  }
}

resource "aws_lexv2models_intent" "create_order" {
  bot_id      = aws_lexv2models_bot.lex_bot.id
  bot_version = "DRAFT"
  locale_id   = aws_lexv2models_bot_locale.lex_locale.locale_id
  name        = "CreateOrder"

  sample_utterance {
    utterance = "create an order"
  }

  sample_utterance {
    utterance = "i need a service"
  }

  sample_utterance {
    utterance = "register a service order"
  }

  dynamic "slot_priority" {
    for_each = var.enable_slot_priority ? [1] : []
    content {
      priority = 1
      slot_id  = aws_lexv2models_slot.create_order_service_type.slot_id
    }
  }

  dynamic "slot_priority" {
    for_each = var.enable_slot_priority ? [1] : []
    content {
      priority = 2
      slot_id  = aws_lexv2models_slot.create_order_location.slot_id
    }
  }

  dynamic "slot_priority" {
    for_each = var.enable_slot_priority ? [1] : []
    content {
      priority = 3
      slot_id  = aws_lexv2models_slot.create_order_priority.slot_id
    }
  }

  depends_on = [aws_lexv2models_bot_locale.lex_locale]
}

resource "aws_lexv2models_slot" "create_order_service_type" {
  bot_id       = aws_lexv2models_bot.lex_bot.id
  bot_version  = "DRAFT"
  locale_id    = aws_lexv2models_bot_locale.lex_locale.locale_id
  intent_id    = aws_lexv2models_intent.create_order.intent_id
  name         = "service_type"
  slot_type_id = "AMAZON.AlphaNumeric"

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries               = 3
      message_selection_strategy = "Random"
      allow_interrupt           = true
      message_group {
        message {
          plain_text_message { value = "What service type do you need?" }
        }
      }

      dynamic "prompt_attempts_specification" {
        for_each = local.lex_prompt_attempts_all
        content {
          map_block_key = prompt_attempts_specification.key

          allowed_input_types {
            allow_audio_input = prompt_attempts_specification.value.allow_audio_input
            allow_dtmf_input  = prompt_attempts_specification.value.allow_dtmf_input
          }

          audio_and_dtmf_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.audio_start_timeout

            audio_specification {
              end_timeout_ms = prompt_attempts_specification.value.audio_end_timeout
              max_length_ms  = prompt_attempts_specification.value.audio_max_length_ms
            }

            dtmf_specification {
              deletion_character = prompt_attempts_specification.value.dtmf_deletion_char
              end_character      = prompt_attempts_specification.value.dtmf_end_char
              end_timeout_ms     = prompt_attempts_specification.value.dtmf_end_timeout_ms
              max_length         = prompt_attempts_specification.value.dtmf_max_length
            }
          }

          text_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.text_start_timeout_ms
          }

          allow_interrupt = prompt_attempts_specification.value.allow_interrupt
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "create_order_location" {
  bot_id       = aws_lexv2models_bot.lex_bot.id
  bot_version  = "DRAFT"
  locale_id    = aws_lexv2models_bot_locale.lex_locale.locale_id
  intent_id    = aws_lexv2models_intent.create_order.intent_id
  name         = "location"
  slot_type_id = "AMAZON.City"

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries               = 3
      message_selection_strategy = "Random"
      allow_interrupt           = true
      message_group {
        message {
          plain_text_message { value = "In what city?" }
        }
      }

      dynamic "prompt_attempts_specification" {
        for_each = local.lex_prompt_attempts_all
        content {
          map_block_key = prompt_attempts_specification.key

          allowed_input_types {
            allow_audio_input = prompt_attempts_specification.value.allow_audio_input
            allow_dtmf_input  = prompt_attempts_specification.value.allow_dtmf_input
          }

          audio_and_dtmf_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.audio_start_timeout

            audio_specification {
              end_timeout_ms = prompt_attempts_specification.value.audio_end_timeout
              max_length_ms  = prompt_attempts_specification.value.audio_max_length_ms
            }

            dtmf_specification {
              deletion_character = prompt_attempts_specification.value.dtmf_deletion_char
              end_character      = prompt_attempts_specification.value.dtmf_end_char
              end_timeout_ms     = prompt_attempts_specification.value.dtmf_end_timeout_ms
              max_length         = prompt_attempts_specification.value.dtmf_max_length
            }
          }

          text_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.text_start_timeout_ms
          }

          allow_interrupt = prompt_attempts_specification.value.allow_interrupt
        }
      }
    }
  }
}

resource "aws_lexv2models_slot" "create_order_priority" {
  bot_id       = aws_lexv2models_bot.lex_bot.id
  bot_version  = "DRAFT"
  locale_id    = aws_lexv2models_bot_locale.lex_locale.locale_id
  intent_id    = aws_lexv2models_intent.create_order.intent_id
  name         = "priority"
  slot_type_id = "AMAZON.AlphaNumeric"

  value_elicitation_setting {
    slot_constraint = "Optional"
    prompt_specification {
      max_retries               = 3
      message_selection_strategy = "Random"
      allow_interrupt           = true
      message_group {
        message {
          plain_text_message { value = "Do you want to set a priority?" }
        }
      }

      dynamic "prompt_attempts_specification" {
        for_each = local.lex_prompt_attempts_all
        content {
          map_block_key = prompt_attempts_specification.key

          allowed_input_types {
            allow_audio_input = prompt_attempts_specification.value.allow_audio_input
            allow_dtmf_input  = prompt_attempts_specification.value.allow_dtmf_input
          }

          audio_and_dtmf_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.audio_start_timeout

            audio_specification {
              end_timeout_ms = prompt_attempts_specification.value.audio_end_timeout
              max_length_ms  = prompt_attempts_specification.value.audio_max_length_ms
            }

            dtmf_specification {
              deletion_character = prompt_attempts_specification.value.dtmf_deletion_char
              end_character      = prompt_attempts_specification.value.dtmf_end_char
              end_timeout_ms     = prompt_attempts_specification.value.dtmf_end_timeout_ms
              max_length         = prompt_attempts_specification.value.dtmf_max_length
            }
          }

          text_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.text_start_timeout_ms
          }

          allow_interrupt = prompt_attempts_specification.value.allow_interrupt
        }
      }
    }
  }
}

resource "aws_lexv2models_intent" "check_order_status" {
  bot_id      = aws_lexv2models_bot.lex_bot.id
  bot_version = "DRAFT"
  locale_id   = aws_lexv2models_bot_locale.lex_locale.locale_id
  name        = "CheckOrderStatus"

  sample_utterance {
    utterance = "check order status"
  }

  sample_utterance {
    utterance = "what is the status of my order"
  }

  sample_utterance {
    utterance = "order status"
  }

  dynamic "slot_priority" {
    for_each = var.enable_slot_priority ? [1] : []
    content {
      priority = 1
      slot_id  = aws_lexv2models_slot.check_order_status_order_id.slot_id
    }
  }

  depends_on = [aws_lexv2models_bot_locale.lex_locale]
}

resource "aws_lexv2models_slot" "check_order_status_order_id" {
  bot_id       = aws_lexv2models_bot.lex_bot.id
  bot_version  = "DRAFT"
  locale_id    = aws_lexv2models_bot_locale.lex_locale.locale_id
  intent_id    = aws_lexv2models_intent.check_order_status.intent_id
  name         = "order_id"
  slot_type_id = "AMAZON.AlphaNumeric"

  value_elicitation_setting {
    slot_constraint = "Required"
    prompt_specification {
      max_retries               = 3
      message_selection_strategy = "Random"
      allow_interrupt           = true
      message_group {
        message {
          plain_text_message { value = "Provide your order id please." }
        }
      }

      dynamic "prompt_attempts_specification" {
        for_each = local.lex_prompt_attempts_all
        content {
          map_block_key = prompt_attempts_specification.key

          allowed_input_types {
            allow_audio_input = prompt_attempts_specification.value.allow_audio_input
            allow_dtmf_input  = prompt_attempts_specification.value.allow_dtmf_input
          }

          audio_and_dtmf_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.audio_start_timeout

            audio_specification {
              end_timeout_ms = prompt_attempts_specification.value.audio_end_timeout
              max_length_ms  = prompt_attempts_specification.value.audio_max_length_ms
            }

            dtmf_specification {
              deletion_character = prompt_attempts_specification.value.dtmf_deletion_char
              end_character      = prompt_attempts_specification.value.dtmf_end_char
              end_timeout_ms     = prompt_attempts_specification.value.dtmf_end_timeout_ms
              max_length         = prompt_attempts_specification.value.dtmf_max_length
            }
          }

          text_input_specification {
            start_timeout_ms = prompt_attempts_specification.value.text_start_timeout_ms
          }

          allow_interrupt = prompt_attempts_specification.value.allow_interrupt
        }
      }
    }
  }
}

resource "aws_lexv2models_intent" "create_ticket" {
  bot_id      = aws_lexv2models_bot.lex_bot.id
  bot_version = "DRAFT"
  locale_id   = aws_lexv2models_bot_locale.lex_locale.locale_id
  name        = "CreateTicket"

  sample_utterance {
    utterance = "i want to create a ticket"
  }

  sample_utterance {
    utterance = "open a support ticket"
  }

  depends_on = [aws_lexv2models_bot_locale.lex_locale]
}

resource "aws_lexv2models_intent" "human_escalation" {
  bot_id      = aws_lexv2models_bot.lex_bot.id
  bot_version = "DRAFT"
  locale_id   = aws_lexv2models_bot_locale.lex_locale.locale_id
  name        = "HumanEscalation"

  sample_utterance {
    utterance = "talk to a human"
  }

  sample_utterance {
    utterance = "transfer to an agent"
  }

  sample_utterance {
    utterance = "escalate my case"
  }

  depends_on = [aws_lexv2models_bot_locale.lex_locale]
}

resource "aws_lexv2models_bot_version" "lex_version" {
  bot_id = aws_lexv2models_bot.lex_bot.id
  locale_specification = {
    (aws_lexv2models_bot_locale.lex_locale.locale_id) = {
      source_bot_version = aws_lexv2models_bot_locale.lex_locale.bot_version
    }
  }

  depends_on = [
    aws_lexv2models_intent.create_order,
    aws_lexv2models_intent.check_order_status,
    aws_lexv2models_intent.create_ticket,
    aws_lexv2models_intent.human_escalation,
    aws_lexv2models_slot.create_order_service_type,
    aws_lexv2models_slot.create_order_location,
    aws_lexv2models_slot.create_order_priority,
    aws_lexv2models_slot.check_order_status_order_id
  ]
}

resource "aws_lambda_permission" "allow_lex" {
  statement_id  = "AllowExecutionFromLex"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.lex_backend.function_name
  principal     = "lexv2.amazonaws.com"
}

# API Gateway removido hasta definir estrategia de exposicion/seguridad
