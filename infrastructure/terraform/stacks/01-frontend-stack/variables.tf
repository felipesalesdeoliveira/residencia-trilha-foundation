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
  default = {
    "Project"   = "residencia-trilha-foundation"
    "ManagedBy" = "terraform"
    "Owner"     = "felipe"
  }
}
