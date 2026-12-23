provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "aws-terraform-infrastructure"
      Environment = "development"
      ManagedBy   = "Terraform"
      Owner       = "Personal"
    }
  }
}