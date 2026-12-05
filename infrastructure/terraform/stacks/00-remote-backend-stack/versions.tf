# Preencha pelo primeiro passo da stack 00 no Residência App.
# Declare as versões e um único provider AWS para a conta do laboratório.
# O roteiro usa us-east-1 e valores literais com placeholders para substituir.
terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region              = var.region
  profile             = var.aws_profile
  allowed_account_ids = [var.aws_account]

  default_tags {
    tags = local.common_tags
  }
}