# This Terraform configuration file sets up the AWS and Databricks providers and specifies the required provider versions.
# It also configures the AWS provider to use the "eu-central-1" region.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    databricks = {
      source  = "databricks/databricks"
      version = "1.147.1"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region  = var.region
  profile = var.profile
}


provider "databricks" {
  # Configuration options
}

