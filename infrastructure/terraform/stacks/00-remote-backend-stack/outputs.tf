# Implemente os outputs state_s3_bucket_id e state_s3_bucket_region do roteiro.
# A frontend stack usará esses valores no backend.tf, depois do apply desta stack.
output "state_s3_bucket_id" {
  description = "ID do bucket S3 para armazenar o state remoto do Terraform."
  value       = aws_s3_bucket.state.id
}

output "state_s3_bucket_region" {
  description = "Região do bucket S3 para armazenar o state remoto do Terraform."
  value       = var.region
}