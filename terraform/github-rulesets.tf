# GitHub Organization Rulesets for Supply Chain Security

# Ruleset: Protect dependency files
resource "github_organization_ruleset" "dependency_protection" {
  name        = "dependency-file-protection"
  target      = "branch"
  enforcement = "active"
  
  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }
  
  # Require PR reviews for dependency changes
  rules {
    required_pull_request {
      required_approving_review_count = 2
      require_code_owner_review       = true
      require_last_push_approval      = true
    }
    
    required_status_checks {
      required_check {
        context = "dependency-review"
      }
      required_check {
        context = "npm-audit"
      }
      required_check {
        context = "typosquat-check"
      }
      strict_required_status_checks_policy = true
    }
  }
  
  # Apply to repositories with package.json
  bypass_actors {
    actor_id    = 1 # Organization admins
    actor_type  = "OrganizationAdmin"
    bypass_mode = "pull_request"
  }
}

# Ruleset: Workflow security
resource "github_organization_ruleset" "workflow_protection" {
  name        = "workflow-security"
  target      = "branch"
  enforcement = "active"
  
  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }
  
  rules {
    required_pull_request {
      required_approving_review_count = 2
      require_code_owner_review       = true
    }
  }
}
