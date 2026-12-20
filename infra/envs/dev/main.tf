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
    key          = "dev/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = "eu-north-1"

  default_tags {
    tags = {
      Project     = "budget-platform"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}

# A free resource that proves the apply and drift workflows.
resource "aws_ssm_parameter" "pipeline_check" {
  #checkov:skip=CKV2_AWS_34:The value is public, so it does not need encryption
  name           = "/budget-platform/dev/pipeline-check"
  description    = "Test value for the Terraform workflows"
  type           = "String"
  insecure_value = "managed-by-terraform"
}

output "environment" {
  description = "Name of this environment."
  value       = "dev"
}
