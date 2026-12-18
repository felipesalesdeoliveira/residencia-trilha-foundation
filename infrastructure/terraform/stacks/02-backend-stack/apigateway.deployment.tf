resource "aws_api_gateway_deployment" "marketplace" {
  rest_api_id = aws_api_gateway_rest_api.marketplace.id

  triggers = {
    redeployment = sha1(jsonencode({
      authorizer = {
        id              = aws_api_gateway_authorizer.cognito.id
        identity_source = aws_api_gateway_authorizer.cognito.identity_source
        provider_arns   = aws_api_gateway_authorizer.cognito.provider_arns
      }
      business_routes = {
        for name, route in local.business_routes : name => {
          resource_id             = route.resource_id
          http_method             = aws_api_gateway_method.business[name].http_method
          authorization           = aws_api_gateway_method.business[name].authorization
          authorizer_id           = aws_api_gateway_method.business[name].authorizer_id
          integration_type        = aws_api_gateway_integration.business[name].type
          integration_http_method = aws_api_gateway_integration.business[name].integration_http_method
          integration_uri         = aws_api_gateway_integration.business[name].uri
        }
      }
      cors_routes = {
        for name, route in local.cors_routes : name => {
          resource_id                     = route.resource_id
          http_method                     = aws_api_gateway_method.cors[name].http_method
          authorization                   = aws_api_gateway_method.cors[name].authorization
          integration_type                = aws_api_gateway_integration.cors[name].type
          request_templates               = aws_api_gateway_integration.cors[name].request_templates
          method_response_parameters      = aws_api_gateway_method_response.cors[name].response_parameters
          integration_response_parameters = aws_api_gateway_integration_response.cors[name].response_parameters
        }
      }
      gateway_responses = {
        default_4xx = {
          response_type       = aws_api_gateway_gateway_response.default_4xx.response_type
          response_parameters = aws_api_gateway_gateway_response.default_4xx.response_parameters
        }
        default_5xx = {
          response_type       = aws_api_gateway_gateway_response.default_5xx.response_type
          response_parameters = aws_api_gateway_gateway_response.default_5xx.response_parameters
        }
      }
    }))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_integration.business,
    aws_api_gateway_integration_response.cors,
    aws_api_gateway_gateway_response.default_4xx,
    aws_api_gateway_gateway_response.default_5xx,
  ]
}

resource "aws_api_gateway_stage" "prod" {
  rest_api_id   = aws_api_gateway_rest_api.marketplace.id
  deployment_id = aws_api_gateway_deployment.marketplace.id
  stage_name    = local.api_stage_name

  xray_tracing_enabled = true
}
