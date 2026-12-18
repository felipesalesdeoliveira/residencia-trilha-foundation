# Reservado para o opcional 1: parametrizar a infraestrutura com variables.
# No roteiro principal, use os valores literais indicados em cada snippet.
variable "aws_account" {
  description = "Conta AWS da Residência."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account))
    error_message = "aws_account deve conter os 12 dígitos da conta NonProd autorizada."
  }
}

variable "aws_profile" {
  description = "Profile AWS usado na Residência."
  type        = string
  default     = "fso-nonprod-residenciafrontendprovisioner"
}
variable "region" {
  description = "Região AWS para provisionamento dos recursos."
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "Nome do bucket S3 do frontend."
  type        = string
  default     = "residencia-frontend-fso-cloud-nonprod"
}

variable "oac_name" {
  description = "Nome do Origin Access Control do CloudFront."
  type        = string
  default     = "residencia-frontend-oac"
}

variable "frontend_domain" {
  description = "Domínio customizado do frontend."
  type        = string
  default     = "frontend.nonprod.fsocloudconsulting.com"
}

variable "route53_zone_name" {
  description = "Nome da zona pública existente no Route 53."
  type        = string
  default     = "nonprod.fsocloudconsulting.com"
}

variable "tags" {
  description = "A map of tags to apply to resources"
  type        = map(string)

  validation {
    condition = length(var.tags) == 3 && try(
      var.tags.Project == "residencia-trilha-foundation" &&
      var.tags.ManagedBy == "terraform" &&
      length(trimspace(var.tags.Owner)) > 0,
      false,
    )
    error_message = "tags deve conter Project, ManagedBy e um Owner não vazio."
  }
}
