# Reservado para o opcional 1: parametrizar a infraestrutura com variables.
# No roteiro principal, use os valores literais indicados em cada snippet.
variable "aws_account" {
  description = "Conta AWS do laboratório."
  type        = string
  default     = "692631066365"
}

variable "aws_profile" {
  description = "Profile AWS usado no laboratório."
  type        = string
  default     = "default"
}
variable "region" {
  description = "Região AWS para provisionamento dos recursos."
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "Nome do bucket S3 do frontend."
  type        = string
  default     = "residencia-foundation-frontend-1a2s3d4f"
}

variable "oac_name" {
  description = "Nome do Origin Access Control do CloudFront."
  type        = string
  default     = "residencia-foundation-frontend-oac"
}

variable "frontend_domain" {
  description = "Domínio customizado do frontend."
  type        = string
  default     = "frontend.fsocloudconsulting.com"
}

variable "route53_zone_name" {
  description = "Nome da zona pública existente no Route 53."
  type        = string
  default     = "fsocloudconsulting.com"
}
