# Construye el zip de la Lambda antes de aplicar
powershell -ExecutionPolicy Bypass -File scripts/build.ps1
terraform -chdir=infra/terraform init
terraform -chdir=infra/validate
terraform -chdir=infra/plan
terraform -chdir=infra/terraform apply -auto-approve
