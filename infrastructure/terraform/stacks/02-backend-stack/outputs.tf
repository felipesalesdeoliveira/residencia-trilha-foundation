output "api_url" {
  description = "URL base da API Gateway usada pelo frontend."
  value       = aws_api_gateway_stage.prod.invoke_url
}

output "cognito_user_pool_id" {
  description = "ID do Cognito user pool usado pelo frontend."
  value       = aws_cognito_user_pool.marketplace.id
}

output "cognito_user_pool_client_id" {
  description = "ID do app client público usado pelo frontend."
  value       = aws_cognito_user_pool_client.web.id
}

output "aws_region" {
  description = "Região AWS do backend."
  value       = var.region
}
