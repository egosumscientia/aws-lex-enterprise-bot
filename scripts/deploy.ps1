# Construye el zip de la Lambda antes de aplicar
powershell -ExecutionPolicy Bypass -File scripts/build.ps1
terraform -chdir=infra/terraform init
terraform validate
terraform plan
terraform -chdir=infra/terraform apply -auto-approve
