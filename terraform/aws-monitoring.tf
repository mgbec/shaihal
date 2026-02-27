# S3 bucket for security logs and audit trails
resource "aws_s3_bucket" "security_logs" {
  bucket = "supply-chain-security-logs-${var.environment}"
}

resource "aws_s3_bucket_versioning" "security_logs" {
  bucket = aws_s3_bucket.security_logs.id
  
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_encryption" "security_logs" {
  bucket = aws_s3_bucket.security_logs.id
  
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "security_logs" {
  bucket = aws_s3_bucket.security_logs.id
  
  rule {
    id     = "archive-old-logs"
    status = "Enabled"
    
    transition {
      days          = 90
      storage_class = "GLACIER"
    }
    
    expiration {
      days = 365
    }
  }
}

# SNS topic for security alerts
resource "aws_sns_topic" "security_alerts" {
  name = "supply-chain-security-alerts"
}

resource "aws_sns_topic_subscription" "email_alerts" {
  count     = length(var.security_team_emails)
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.security_team_emails[count.index]
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "security_logs" {
  name              = "/aws/supply-chain-security"
  retention_in_days = 90
}

# EventBridge rule for scheduled scans
resource "aws_cloudwatch_event_rule" "daily_scan" {
  name                = "supply-chain-daily-scan"
  description         = "Trigger daily security scan"
  schedule_expression = "cron(0 9 * * ? *)" # 9 AM UTC daily
}

resource "aws_cloudwatch_event_target" "daily_scan" {
  rule      = aws_cloudwatch_event_rule.daily_scan.name
  target_id = "DependencyScanner"
  arn       = aws_lambda_function.dependency_scanner.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.dependency_scanner.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily_scan.arn
}
