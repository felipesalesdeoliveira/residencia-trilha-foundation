locals {
  runtime_boundary_arn = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:policy/backend-runtime-boundary"
}

resource "aws_iam_role" "catalog" {
  name                 = local.catalog_role_name
  path                 = local.lambda_role_path
  assume_role_policy   = data.aws_iam_policy_document.lambda_assume_role.json
  permissions_boundary = local.runtime_boundary_arn
}

resource "aws_iam_role" "order_api" {
  name                 = local.order_api_role_name
  path                 = local.lambda_role_path
  assume_role_policy   = data.aws_iam_policy_document.lambda_assume_role.json
  permissions_boundary = local.runtime_boundary_arn
}

resource "aws_iam_role" "order_processor" {
  name                 = local.order_processor_role_name
  path                 = local.lambda_role_path
  assume_role_policy   = data.aws_iam_policy_document.lambda_assume_role.json
  permissions_boundary = local.runtime_boundary_arn
}

data "aws_iam_policy_document" "catalog" {
  statement {
    sid = "MarketplaceTable"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:DeleteItem",
      "dynamodb:Scan",
    ]
    resources = [aws_dynamodb_table.marketplace.arn]
  }

  statement {
    sid = "ProductImages"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
    ]
    resources = ["${aws_s3_bucket.product_images.arn}/*"]
  }

  statement {
    sid = "FunctionLogs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.catalog.arn}:*"]
  }

  statement {
    sid = "XRayTelemetry"
    actions = [
      "xray:PutTraceSegments",
      "xray:PutTelemetryRecords",
    ]
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "order_api" {
  statement {
    sid = "MarketplaceTable"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:Scan",
    ]
    resources = [aws_dynamodb_table.marketplace.arn]
  }

  statement {
    sid       = "PublishOrderEvents"
    actions   = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.order_events.arn]
  }

  statement {
    sid = "FunctionLogs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.order_api.arn}:*"]
  }

  statement {
    sid = "XRayTelemetry"
    actions = [
      "xray:PutTraceSegments",
      "xray:PutTelemetryRecords",
    ]
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "order_processor" {
  statement {
    sid = "MarketplaceTable"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
    ]
    resources = [aws_dynamodb_table.marketplace.arn]
  }

  statement {
    sid = "ConsumeOrderEvents"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility",
    ]
    resources = [aws_sqs_queue.order_events.arn]
  }

  statement {
    sid = "FunctionLogs"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.order_processor.arn}:*"]
  }

  statement {
    sid = "XRayTelemetry"
    actions = [
      "xray:PutTraceSegments",
      "xray:PutTelemetryRecords",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "catalog" {
  name   = "${local.resource_prefix}-catalog-runtime"
  role   = aws_iam_role.catalog.id
  policy = data.aws_iam_policy_document.catalog.json
}

resource "aws_iam_role_policy" "order_api" {
  name   = "${local.resource_prefix}-order-api-runtime"
  role   = aws_iam_role.order_api.id
  policy = data.aws_iam_policy_document.order_api.json
}

resource "aws_iam_role_policy" "order_processor" {
  name   = "${local.resource_prefix}-order-processor-runtime"
  role   = aws_iam_role.order_processor.id
  policy = data.aws_iam_policy_document.order_processor.json
}
