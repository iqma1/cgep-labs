#main.tf: resources file; uses the answers provided

#requirements list - defines what version of Terraform is needed, with 2 plugins: aws + random (to make bucket names unique)
terraform {
  required_version = ">= 1.6" #required version needed; 1.6 or above
  required_providers {
    aws    = { source = "hashicorp/aws", version = "~> 5.0" }
    random = { source = "hashicorp/random", version = "~> 3.6" }
  }
}

#build everything in aws's us-east-1
provider "aws" {
  region = "us-east-1"

  #CM-6 ("Configuration Settings" control in NIST SP 800-53): required compliance tags applied to every
  #taggable resource by default. Removes the chance of forgetting them.
  default_tags {
    tags = {
      Project         = var.project_name #this is fill-in-the-blank; will be defined in variables.tf
      Environment     = var.environment #this is fill-in-the-blank; will be defined in variables.tf
      ManagedBy       = "terraform"
      ComplianceScope = "cge-p-lab"
    }
  }
}

#generates a random code to add to bucket names
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

#comes up with the names for my two buckets once, so I can reuse them
locals {
  effective_suffix = var.bucket_suffix != "" ? var.bucket_suffix : random_id.bucket_suffix.hex
  primary_name     = "${var.project_name}-${var.environment}-data-${local.effective_suffix}"
  log_name         = "${var.project_name}-${var.environment}-logs-${local.effective_suffix}"
}

#creates an aws s3 bucket, gives it the name I came up with above
resource "aws_s3_bucket" "primary" {
  bucket = local.primary_name
}

# SC-28: Protection of information at rest.
# AES-256 keeps this lab simple. The commented block below shows how you'd
# switch to KMS-managed keys, covered in a later lab.
# encrypts everything in the data bucket

resource "aws_s3_bucket_server_side_encryption_configuration" "primary" {
  bucket = aws_s3_bucket.primary.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }

  #said switching to KMS-managed keys
  # KMS teaser:
  # rule {
  #   apply_server_side_encryption_by_default {
  #     sse_algorithm     = "aws:kms"
  #     kms_master_key_id = aws_kms_key.bucket.arn
  #   }
  #   bucket_key_enabled = true
  # }
}

# CM-6: Versioning preserves prior object states for recovery and audit.
#keeping old versions of the files in my data bucket

resource "aws_s3_bucket_versioning" "primary" {
  bucket = aws_s3_bucket.primary.id
  versioning_configuration {
    status = "Enabled"
  }
}

# AC-3: Access control, explicit deny on every public access vector.
# dont let my bucket be made public; aws treats each flag below as independent doors into the bucket
# leaving any single one of them open will defeat the purpose of this control

resource "aws_s3_bucket_public_access_block" "primary" {
  bucket                  = aws_s3_bucket.primary.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# AU-3 / AU-6: Content of audit records + audit review.

# creates a second bucket to hold access logs
resource "aws_s3_bucket" "log" {
  bucket = local.log_name
}

# allow ACLs on log buckets, and make me the owners of all files.
resource "aws_s3_bucket_ownership_controls" "log" {
  bucket = aws_s3_bucket.log.id
  rule {
    object_ownership = "BucketOwnerPreferred" #all ACLs are disabled except for here, where its switching back on.
  }
}

#aws's log service can write logs into my log bucket
resource "aws_s3_bucket_acl" "log" {
  depends_on = [aws_s3_bucket_ownership_controls.log]
  bucket     = aws_s3_bucket.log.id
  acl        = "log-delivery-write"
}

#encrypt the log bucket with AES-256
resource "aws_s3_bucket_server_side_encryption_configuration" "log" {
  bucket = aws_s3_bucket.log.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

#dont make my log bucket public
resource "aws_s3_bucket_public_access_block" "log" {
  bucket                  = aws_s3_bucket.log.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

#this wires up AU-3: tells primary bucket to send access logs to our log bucket
resource "aws_s3_bucket_logging" "primary" {
  bucket        = aws_s3_bucket.primary.id
  target_bucket = aws_s3_bucket.log.id
  target_prefix = "access-logs/"
}