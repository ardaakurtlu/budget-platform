terraform {
  backend "s3" {
    bucket       = "budget-platform-tfstate-9f3c71"
    key          = "bootstrap/terraform.tfstate"
    region       = "eu-north-1"
    profile      = "task-api-terraform"
    encrypt      = true
    use_lockfile = true
  }
}
