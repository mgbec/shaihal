# Secrets Manager for sensitive credentials

resource "aws_secretsmanager_secret" "github_token" {
  name        = "supply-chain-security/github-token"
  description = "GitHub token for security automation"
  
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "github_token" {
  secret_id     = aws_secretsmanager_secret.github_token.id
  secret_string = var.github_token
}

resource "aws_secretsmanager_secret" "slack_webhook" {
  name        = "supply-chain-security/slack-webhook"
  description = "Slack webhook for security alerts"
  
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "slack_webhook" {
  secret_id     = aws_secretsmanager_secret.slack_webhook.id
  secret_string = var.slack_webhook_url
}

# KMS key for encryption
resource "aws_kms_key" "security" {
  description             = "KMS key for supply chain security"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

resource "aws_kms_alias" "security" {
  name          = "alias/supply-chain-security"
  target_key_id = aws_kms_key.security.key_id
}
