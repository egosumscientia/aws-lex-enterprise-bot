# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Sufijo unico por corrida para evitar colisiones de nombre en Lex (timestamp con milisegundos + aleatorio corto)
$intentSuffix = "$(Get-Date -Format 'yyyyMMddHHmmssfff')_$([guid]::NewGuid().ToString('N').Substring(6))"

# Despliegue de infraestructura y definiciones Lex (solo DRAFT, sin build/version/alias)
Push-Location "terraform"
terraform init
terraform validate
terraform apply -auto-approve -var "intent_suffix=$intentSuffix"
Pop-Location
