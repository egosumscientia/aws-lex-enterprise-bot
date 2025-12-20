# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Destruye recursos (stack unico en terraform)
Push-Location "terraform"
terraform init
terraform destroy -auto-approve
Pop-Location
