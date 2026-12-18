resource "aws_lambda_function" "catalog" {
  function_name = local.catalog_function_name
  role          = aws_iam_role.catalog.arn
  runtime       = "nodejs24.x"
  handler       = "index.handler"
  architectures = ["arm64"]

  filename         = local.catalog_zip
  source_code_hash = filebase64sha256(local.catalog_zip)

  memory_size = 256
  timeout     = 15

  tracing_config {
    mode = "Active"
  }

  environment {
    variables = {
      DATA_SOURCE              = "dynamodb"
      MARKETPLACE_TABLE_NAME   = aws_dynamodb_table.marketplace.name
      PRODUCT_IMAGES_BUCKET    = aws_s3_bucket.product_images.id
      UPLOAD_URL_TTL_SECONDS   = "900"
      DOWNLOAD_URL_TTL_SECONDS = "3600"
      ALLOWED_ORIGIN           = var.allowed_origin
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.catalog,
    aws_iam_role_policy.catalog,
  ]
}

resource "aws_lambda_function" "order_api" {
  function_name = local.order_api_function_name
  role          = aws_iam_role.order_api.arn
  runtime       = "dotnet8"
  handler       = "Residencia.Foundation.Orders::Residencia.Foundation.Orders.Function::FunctionHandler"
  architectures = ["arm64"]

  filename         = local.order_api_zip
  source_code_hash = filebase64sha256(local.order_api_zip)

  memory_size = 256
  timeout     = 15

  tracing_config {
    mode = "Active"
  }

  environment {
    variables = {
      DATA_SOURCE            = "dynamodb"
      MARKETPLACE_TABLE_NAME = aws_dynamodb_table.marketplace.name
      ORDER_QUEUE_URL        = aws_sqs_queue.order_events.url
      ALLOWED_ORIGIN         = var.allowed_origin
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.order_api,
    aws_iam_role_policy.order_api,
  ]
}

resource "aws_lambda_function" "order_processor" {
  function_name = local.order_processor_function_name
  role          = aws_iam_role.order_processor.arn
  runtime       = "nodejs24.x"
  handler       = "index.handler"
  architectures = ["arm64"]

  filename         = local.order_processor_zip
  source_code_hash = filebase64sha256(local.order_processor_zip)

  memory_size = 256
  timeout     = 15

  tracing_config {
    mode = "Active"
  }

  environment {
    variables = {
      DATA_SOURCE            = "dynamodb"
      MARKETPLACE_TABLE_NAME = aws_dynamodb_table.marketplace.name
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.order_processor,
    aws_iam_role_policy.order_processor,
  ]
}
