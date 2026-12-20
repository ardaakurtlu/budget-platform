terraform {
  required_version = "~> 1.17.0"

  backend "s3" {
    bucket       = "budget-platform-tfstate-9f3c71"
    key          = "prod/terraform.tfstate"
    region       = "eu-north-1"
    profile      = "task-api-terraform"
    encrypt      = true
    use_lockfile = true
  }
}

output "environment" {
  description = "Name of this environment."
  value       = "prod"
}
