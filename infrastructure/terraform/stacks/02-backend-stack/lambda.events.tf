resource "aws_lambda_permission" "api_gateway" {
  for_each = local.business_routes

  statement_id  = "AllowApiGateway-${each.key}"
  action        = "lambda:InvokeFunction"
  function_name = each.value.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.marketplace.execution_arn}/${local.api_stage_name}/${each.value.http_method}/${each.value.permission_path}"
}

resource "aws_lambda_event_source_mapping" "order_events" {
  event_source_arn        = aws_sqs_queue.order_events.arn
  function_name           = aws_lambda_function.order_processor.arn
  batch_size              = 10
  enabled                 = true
  function_response_types = ["ReportBatchItemFailures"]

  depends_on = [aws_iam_role_policy.order_processor]
}
