variable "aws_account" {
  description = "Conta AWS NonProd autorizada para a stack de backend."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account))
    error_message = "aws_account deve conter os 12 dígitos da conta NonProd autorizada."
  }
}

variable "aws_profile" {
  description = "Profile AWS dedicado ao provisionamento do backend."
  type        = string
  default     = "fso-nonprod-residenciabackendprovisioner"

  validation {
    condition     = var.aws_profile == "fso-nonprod-residenciabackendprovisioner"
    error_message = "aws_profile deve permanecer igual ao profile dedicado aprovado."
  }
}

variable "region" {
  description = "Região AWS dos recursos do backend."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = var.region == "us-east-1"
    error_message = "region deve permanecer igual a us-east-1."
  }
}

variable "allowed_origin" {
  description = "Origem HTTPS autorizada nos CORS da API e do bucket de imagens."
  type        = string
  default     = "https://frontend.nonprod.fsocloudconsulting.com"

  validation {
    condition     = var.allowed_origin == "https://frontend.nonprod.fsocloudconsulting.com"
    error_message = "allowed_origin deve permanecer igual à origem aprovada no ADR."
  }
}

variable "tags" {
  description = "Tags obrigatórias do laboratório."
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
