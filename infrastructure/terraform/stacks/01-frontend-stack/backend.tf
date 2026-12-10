# Antes do terraform init, adicione o trecho backend.tf completo do App.
# Preencha bucket, key, region, profile e allowed_account_ids do laboratório.
# O bucket e a região vêm dos outputs da 00-remote-backend-stack já aplicada.
# Não use var.* nem copie o state local da stack anterior.
# Inclua use_lockfile = true para bloquear operações concorrentes no state.
terraform {
  backend "s3" {
    bucket              = "residencia-remote-backend-fso-cloud-nonprod"
    key                 = "residencia-foundation/01-frontend-stack.tfstate"
    region              = "us-east-1"
    profile             = "fso-nonprod-admin"
    allowed_account_ids = ["934364945567"]
    encrypt             = true
    use_lockfile        = true
  }
}
