terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
  
  backend "s3" {
    bucket         = "your-company-terraform-state"
    key            = "security/supply-chain/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = "SupplyChainSecurity"
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}

provider "github" {
  owner = var.github_organization
  token = var.github_token
}
