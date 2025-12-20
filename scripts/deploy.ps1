# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Fase 1: estructura base (bot, intents, slots sin prioridades)
Push-Location "phase1"
terraform init
terraform validate
terraform apply -auto-approve
Pop-Location

# Fase 2: aplica slot_priority sobre intents usando state de fase 1
Push-Location "phase2"
terraform init
terraform validate
terraform apply -auto-approve
Pop-Location
