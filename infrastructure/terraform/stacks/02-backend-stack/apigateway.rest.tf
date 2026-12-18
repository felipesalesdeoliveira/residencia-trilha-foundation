resource "aws_api_gateway_rest_api" "marketplace" {
  name = local.api_name

  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

resource "aws_api_gateway_resource" "products" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "products"
}

resource "aws_api_gateway_resource" "product" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_resource.products.id
  path_part   = "{id}"
}

resource "aws_api_gateway_resource" "orders" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "orders"
}

resource "aws_api_gateway_resource" "seller" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_rest_api.marketplace.root_resource_id
  path_part   = "seller"
}

resource "aws_api_gateway_resource" "seller_orders" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id
  parent_id   = aws_api_gateway_resource.seller.id
  path_part   = "orders"
}

resource "aws_api_gateway_authorizer" "cognito" {
  name            = "${local.resource_prefix}-cognito"
  rest_api_id     = aws_api_gateway_rest_api.marketplace.id
  type            = "COGNITO_USER_POOLS"
  identity_source = "method.request.header.Authorization"
  provider_arns   = [aws_cognito_user_pool.marketplace.arn]
}
