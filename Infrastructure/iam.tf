# This Terraform configuration file defines an AWS IAM role and policy for read-only access 
#to an S3 bucket named "cdebite-central-storage". The IAM role is assumed by Databricks, 
#and the policy allows listing the bucket and getting objects from it.


/* data "aws_iam_policy_document" "assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type = "AWS"
      identifiers = ["arn:aws:iam::414351767826:role/unity-catalog-prod-UCMasterRole-14S5ZJVKOTYTL",
      "arn:aws:iam::852168981897:role/cdebite-databricks-s3-read-role"]
    }

    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [var.databricks_external_id]
    }
  }
}

# This Terraform configuration file defines an AWS IAM role named "cdebite-databricks-read-only-role"
resource "aws_iam_role" "databricks_role" {
  name               = "cdebite-databricks-s3-read-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}


# This Terraform configuration file defines an AWS IAM policy document that allows read access to the S3 bucket "cdebite-central-storage" and its objects.
data "aws_iam_policy_document" "s3_read_policy" {
  statement {
    sid       = "AllowBucketReadAccess"
    effect    = "Allow"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = [aws_s3_bucket.cdebite_raw.arn]
  }

  statement {
    sid       = "AllowObjectReadAccess"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:GetObjectVersion"]
    resources = ["${aws_s3_bucket.cdebite_raw.arn}/*"]
  }
}

# This Terraform configuration file defines an AWS IAM policy named "cdebite-s3-read-policy" that allows read access to the S3 bucket "cdebite-central-storage" and its objects.
resource "aws_iam_policy" "s3_read_policy" {
  name        = "cdebite-s3-read-policy"
  description = "Policy for S3 read access"
  policy      = data.aws_iam_policy_document.s3_read_policy.json
}

# This Terraform configuration file attaches the IAM policy to the IAM role.
resource "aws_iam_role_policy_attachment" "policy_attachment" {
  role       = aws_iam_role.databricks_role.name
  policy_arn = aws_iam_policy.s3_read_policy.arn
}*/
