output "lambda_function_url" {
  description = "URL for GitHub webhook integration"
  value       = aws_lambda_function_url.dependency_scanner.function_url
}

output "s3_bucket_name" {
  description = "S3 bucket for security logs"
  value       = aws_s3_bucket.security_logs.id
}

output "sns_topic_arn" {
  description = "SNS topic for security alerts"
  value       = aws_sns_topic.security_alerts.arn
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for security events"
  value       = aws_cloudwatch_log_group.security_logs.name
}

output "security_policy_repo" {
  description = "GitHub repository for organization security policies"
  value       = github_repository.security_policy.html_url
}
