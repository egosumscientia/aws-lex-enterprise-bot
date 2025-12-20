# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Ir al directorio de Terraform
Set-Location "infra\terraform"

terraform init
terraform validate
terraform plan
terraform apply -auto-approve
