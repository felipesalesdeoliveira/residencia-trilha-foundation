resource "aws_api_gateway_method" "business" {
  for_each = local.business_routes

  rest_api_id   = aws_api_gateway_rest_api.marketplace.id
  resource_id   = each.value.resource_id
  http_method   = each.value.http_method
  authorization = "COGNITO_USER_POOLS"
  authorizer_id = aws_api_gateway_authorizer.cognito.id
}

resource "aws_api_gateway_integration" "business" {
  for_each = local.business_routes

  rest_api_id             = aws_api_gateway_rest_api.marketplace.id
  resource_id             = each.value.resource_id
  http_method             = aws_api_gateway_method.business[each.key].http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = each.value.integration_uri
}
