terraform {
  backend "s3" {
    bucket       = "residencia-remote-backend-fso-cloud-nonprod"
    key          = "residencia-foundation/02-backend-stack.tfstate"
    region       = "us-east-1"
    profile      = "fso-nonprod-residenciabackendprovisioner"
    encrypt      = true
    use_lockfile = true
  }
}
