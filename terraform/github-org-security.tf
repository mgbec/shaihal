# GitHub Organization Security Settings

# Enable security features at org level
resource "github_organization_settings" "security" {
  billing_email = var.security_team_emails[0]
  
  # Security settings
  has_organization_projects               = true
  has_repository_projects                 = true
  default_repository_permission           = "read"
  members_can_create_repositories         = false
  members_can_create_public_repositories  = false
  members_can_create_private_repositories = false
  members_can_fork_private_repositories   = false
  
  # Require 2FA for all members
  two_factor_requirement_enabled = true
}

# Organization-wide security policy
resource "github_repository" "security_policy" {
  name        = ".github"
  description = "Organization-wide security policies and workflows"
  visibility  = "private"
  
  has_issues      = true
  has_wiki        = false
  has_projects    = false
  has_downloads   = false
  auto_init       = true
}

# Deploy security workflow template to .github repo
resource "github_repository_file" "security_workflow_template" {
  repository = github_repository.security_policy.name
  file       = "workflow-templates/security-audit.yml"
  content    = file("${path.module}/../.github/workflows/security-audit.yml")
}
