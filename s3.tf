# =========================================
# S3 Bucket (private, encrypted, lifecycle)
# =========================================

resource "random_uuid" "bucket_suffix" {}

resource "aws_s3_bucket" "private_bucket" {
  bucket        = "csye6225-${random_uuid.bucket_suffix.result}"
  force_destroy = true  # allow deletion even if not empty

  tags = {
    Name = "CSYE6225 Private Bucket"
  }
}



# Enable default AES256 encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  bucket = aws_s3_bucket.private_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Lifecycle rule: STANDARD -> STANDARD_IA after 30 days
resource "aws_s3_bucket_lifecycle_configuration" "lifecycle" {
  bucket = aws_s3_bucket.private_bucket.id

 rule {
    id     = "expire-logs"
    status = "Enabled"

    filter {
      prefix = ""
    }

    expiration {
      days = 30
    }
  }
}
