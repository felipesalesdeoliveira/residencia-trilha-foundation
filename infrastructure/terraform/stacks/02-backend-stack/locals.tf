locals {
  resource_prefix = "residencia-f06"
  api_stage_name  = "prod"

  cognito_user_pool_name        = "${local.resource_prefix}-users"
  cognito_user_pool_client_name = "${local.resource_prefix}-web"
  api_name                      = "${local.resource_prefix}-rest-api"
  marketplace_table_name        = "${local.resource_prefix}-marketplace"
  product_images_bucket_name    = "residencia-backend-fso-cloud-nonprod"
  order_queue_name              = "${local.resource_prefix}-order-events"
  order_dead_letter_queue_name  = "${local.resource_prefix}-order-events-dlq"

  catalog_function_name         = "${local.resource_prefix}-catalog-api"
  order_api_function_name       = "${local.resource_prefix}-order-api"
  order_processor_function_name = "${local.resource_prefix}-order-processor"

  catalog_role_name         = "${local.resource_prefix}-catalog-runtime"
  order_api_role_name       = "${local.resource_prefix}-order-api-runtime"
  order_processor_role_name = "${local.resource_prefix}-order-processor-runtime"

  lambda_role_path = "/residencia/runtime/"

  catalog_zip         = "${path.module}/../../../../backend/lambdas/01-catalog-backend-api-lambda/catalog-backend-api-lambda.zip"
  order_api_zip       = "${path.module}/../../../../backend/lambdas/02-order-backend-api-lambda/order-backend-api-lambda.zip"
  order_processor_zip = "${path.module}/../../../../backend/lambdas/03-order-processor-lambda/order-processor-lambda.zip"

  business_routes = {
    list_products = {
      http_method     = "GET"
      resource_id     = aws_api_gateway_resource.products.id
      integration_uri = aws_lambda_function.catalog.invoke_arn
      function_name   = aws_lambda_function.catalog.function_name
      permission_path = "products"
    }
    create_product = {
      http_method     = "POST"
      resource_id     = aws_api_gateway_resource.products.id
      integration_uri = aws_lambda_function.catalog.invoke_arn
      function_name   = aws_lambda_function.catalog.function_name
      permission_path = "products"
    }
    update_product = {
      http_method     = "PUT"
      resource_id     = aws_api_gateway_resource.product.id
      integration_uri = aws_lambda_function.catalog.invoke_arn
      function_name   = aws_lambda_function.catalog.function_name
      permission_path = "products/*"
    }
    delete_product = {
      http_method     = "DELETE"
      resource_id     = aws_api_gateway_resource.product.id
      integration_uri = aws_lambda_function.catalog.invoke_arn
      function_name   = aws_lambda_function.catalog.function_name
      permission_path = "products/*"
    }
    list_buyer_orders = {
      http_method     = "GET"
      resource_id     = aws_api_gateway_resource.orders.id
      integration_uri = aws_lambda_function.order_api.invoke_arn
      function_name   = aws_lambda_function.order_api.function_name
      permission_path = "orders"
    }
    create_order = {
      http_method     = "POST"
      resource_id     = aws_api_gateway_resource.orders.id
      integration_uri = aws_lambda_function.order_api.invoke_arn
      function_name   = aws_lambda_function.order_api.function_name
      permission_path = "orders"
    }
    list_seller_orders = {
      http_method     = "GET"
      resource_id     = aws_api_gateway_resource.seller_orders.id
      integration_uri = aws_lambda_function.order_api.invoke_arn
      function_name   = aws_lambda_function.order_api.function_name
      permission_path = "seller/orders"
    }
  }

  cors_routes = {
    products = {
      resource_id     = aws_api_gateway_resource.products.id
      allowed_methods = "GET,POST,OPTIONS"
    }
    product = {
      resource_id     = aws_api_gateway_resource.product.id
      allowed_methods = "PUT,DELETE,OPTIONS"
    }
    orders = {
      resource_id     = aws_api_gateway_resource.orders.id
      allowed_methods = "GET,POST,OPTIONS"
    }
    seller_orders = {
      resource_id     = aws_api_gateway_resource.seller_orders.id
      allowed_methods = "GET,OPTIONS"
    }
  }
}
