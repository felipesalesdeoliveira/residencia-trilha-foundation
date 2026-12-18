resource "aws_cloudwatch_log_group" "catalog" {
  name              = "/aws/lambda/${local.catalog_function_name}"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "order_api" {
  name              = "/aws/lambda/${local.order_api_function_name}"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "order_processor" {
  name              = "/aws/lambda/${local.order_processor_function_name}"
  retention_in_days = 14
}
