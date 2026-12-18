# This Terraform configuration file defines the backend settings for storing the Terraform state in an S3 bucket.
terraform {
  backend "s3" {
    bucket       = "babatunde-terraform-backend"
    key          = "cde-bite/terraform.tfstate"
    region       = "eu-north-1"
    profile      = "personal"
    use_lockfile = true
  }
}
