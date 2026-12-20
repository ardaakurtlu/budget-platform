terraform {
  required_version = "~> 1.17.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
  }

  backend "s3" {
    bucket       = "budget-platform-tfstate-9f3c71"
    key          = "github-actions/terraform.tfstate"
    region       = "eu-north-1"
    profile      = "task-api-terraform"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = "eu-north-1"
  profile = "task-api-terraform"

  default_tags {
    tags = {
      Project   = "budget-platform"
      ManagedBy = "terraform"
    }
  }
}

locals {
  # GitHub adds the owner ID and the repository ID to the subject.
  # A new repository with the same name cannot use these roles.
  subject_prefix = "repo:ardaakurtlu@232031949/budget-platform@1503094335"

  environments     = toset(["dev", "prod"])
  state_bucket_arn = "arn:aws:s3:::budget-platform-tfstate-9f3c71"
  parameter_prefix = "arn:aws:ssm:eu-north-1:${data.aws_caller_identity.current.account_id}:parameter/budget-platform"
}

data "aws_caller_identity" "current" {}

# The devops-task-api project created this provider. An account can have only
# one provider for each URL, so this code reads it and does not manage it.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}
