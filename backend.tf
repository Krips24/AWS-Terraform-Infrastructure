terraform {
  backend "s3" {
    bucket       = "krapansh-terraform-state-388839923553-ap-south-1"
    key          = "aws-terraform-infrastructure/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}