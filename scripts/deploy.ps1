# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Sufijo unico por corrida para evitar colisiones de nombre en Lex (timestamp con milisegundos + aleatorio corto)
$intentSuffix = "$(Get-Date -Format 'yyyyMMddHHmmssfff')_$([guid]::NewGuid().ToString('N').Substring(6))"

# Fase unica: estructura base (bot, intents, slots con prioridades)
Push-Location "terraform"
terraform init
terraform validate
terraform apply -auto-approve -var "intent_suffix=$intentSuffix"
Pop-Location

# No hay segunda fase; todo vive en la carpeta terraform
