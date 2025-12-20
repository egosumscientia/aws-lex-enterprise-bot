# Ejecutar Terraform desde el directorio correcto
terraform -chdir=../infra/terraform init
terraform -chdir=../infra/terraform validate
terraform -chdir=../infra/terraform plan
terraform -chdir=../infra/terraform apply -auto-approve
