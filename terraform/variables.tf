variable "aws_region" {
  description = "AWS region for security infrastructure"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "github_organization" {
  description = "GitHub organization name"
  type        = string
}

variable "github_token" {
  description = "GitHub token with admin:org permissions"
  type        = string
  sensitive   = true
}

variable "slack_webhook_url" {
  description = "Slack webhook URL for security alerts"
  type        = string
  sensitive   = true
}

variable "security_team_emails" {
  description = "Email addresses for security team alerts"
  type        = list(string)
}

variable "malicious_packages" {
  description = "List of known malicious packages to block"
  type        = list(string)
  default = [
    "claud-code", "cloude-code", "cloude", "crypto-locale",
    "crypto-reader-info", "detect-cache", "format-defaults",
    "hardhta", "locale-loader-pro", "naniod", "node-native-bridge",
    "opencraw", "parse-compat", "rimarf", "scan-store",
    "secp256", "suport-color", "veim", "yarsg"
  ]
}
