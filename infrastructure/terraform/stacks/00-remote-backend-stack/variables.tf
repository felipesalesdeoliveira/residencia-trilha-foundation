# Reservado para o opcional 1: parametrizar a infraestrutura com variables.
# No roteiro principal, use os valores literais indicados em cada snippet.
variable "aws_account" {
  description = "Conta AWS da Residência."
  type        = string
  default     = "934364945567"
}

variable "aws_profile" {
  description = "Profile AWS usado na Residência."
  type        = string
  default     = "fso-nonprod-admin"
}
variable "region" {
  description = "Região AWS para provisionamento dos recursos."
  type        = string
  default     = "us-east-1"
}

variable "remote_backend" {
  description = "Nome do bucket S3 para armazenar o state remoto do Terraform."
  type = object({
    bucket = string
  })
  default = {
    bucket = "residencia-remote-backend-fso-cloud-nonprod"
  }
}

variable "tags" {
  description = "A map of tags to apply to resources"
  type        = map(string)
  default = {
    "Project"   = "residencia-trilha-foundation"
    "ManagedBy" = "terraform"
    "Owner"     = "felipe"
  }
}