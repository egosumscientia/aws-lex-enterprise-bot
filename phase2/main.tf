data "terraform_remote_state" "phase1" {
  backend = "local"
  config = {
    path = "../phase1/terraform.tfstate"
  }
}

resource "aws_lexv2models_intent" "create_order" {
  bot_id      = data.terraform_remote_state.phase1.outputs.lex_bot_id
  bot_version = "DRAFT"
  locale_id   = "en_US"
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

  slot_priority {
    priority = 1
    slot_id  = data.terraform_remote_state.phase1.outputs.slot_id_create_order_service_type
  }

  slot_priority {
    priority = 2
    slot_id  = data.terraform_remote_state.phase1.outputs.slot_id_create_order_location
  }

  slot_priority {
    priority = 3
    slot_id  = data.terraform_remote_state.phase1.outputs.slot_id_create_order_priority
  }
}

resource "aws_lexv2models_intent" "check_order_status" {
  bot_id      = data.terraform_remote_state.phase1.outputs.lex_bot_id
  bot_version = "DRAFT"
  locale_id   = "en_US"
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

  slot_priority {
    priority = 1
    slot_id  = data.terraform_remote_state.phase1.outputs.slot_id_check_order_status_order_id
  }
}
