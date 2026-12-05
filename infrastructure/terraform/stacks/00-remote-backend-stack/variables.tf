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
  description = "Nome do bucket S3 para armazenar o state remoto do Terraform."
  type        = string
  default     = "residencia-foundation-tfstate-1a2s3d4f"
}