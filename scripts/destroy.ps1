# Ir al root del repo
Set-Location "$PSScriptRoot\.."

# Destruye en orden inverso al despliegue para respetar dependencias (fase2 -> fase1)
Push-Location "phase2"
terraform init
terraform destroy -auto-approve
Pop-Location

Push-Location "phase1"
terraform init
terraform destroy -auto-approve
Pop-Location
