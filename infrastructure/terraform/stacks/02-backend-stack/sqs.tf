resource "aws_sqs_queue" "order_dead_letter" {
  name                      = local.order_dead_letter_queue_name
  message_retention_seconds = 1209600
}

resource "aws_sqs_queue" "order_events" {
  name                       = local.order_queue_name
  visibility_timeout_seconds = 90

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.order_dead_letter.arn
    maxReceiveCount     = 5
  })
}
