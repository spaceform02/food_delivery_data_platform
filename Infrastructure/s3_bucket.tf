# This Terraform configuration file defines an AWS S3 bucket resource named "cdebite_raw" 
# with the bucket name "cdebite-central-storage". It also enables versioning for the S3 bucket.

resource "aws_s3_bucket" "cdebite_raw" {
  bucket = "cdebite-central-storage"

  tags = {
    Name        = var.name
    Environment = var.environment
    layer       = var.layer
    ManagedBy   = var.managed_by
  }
}

# Enable versioning for the S3 bucket
resource "aws_s3_bucket_versioning" "versioning_example" {
  bucket = aws_s3_bucket.cdebite_raw.id
  versioning_configuration {
    status = "Enabled"
  }
}