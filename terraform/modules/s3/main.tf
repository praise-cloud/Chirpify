# ------------------------------------------------------------------------------
# S3 Raw Event Data Lake Bucket
# ------------------------------------------------------------------------------
resource "aws_s3_bucket" "raw_events" {
  bucket        = "${var.project_name}-${var.environment}-raw-events-data-lake"
  force_destroy = var.environment == "dev" ? true : false

  tags = {
    Name        = "${var.project_name}-${var.environment}-raw-events-data-lake"
    Environment = var.environment
    Role        = "DataLake"
  }
}

# ------------------------------------------------------------------------------
# S3 Public Access Block (Strict Security: Prevent Data Leaks)
# ------------------------------------------------------------------------------
resource "aws_s3_bucket_public_access_block" "block_public" {
  bucket = aws_s3_bucket.raw_events.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ------------------------------------------------------------------------------
# S3 Versioning (Protects Against Accidental Deletion or Ransomware)
# ------------------------------------------------------------------------------
resource "aws_s3_bucket_versioning" "versioning" {
  bucket = aws_s3_bucket.raw_events.id

  versioning_configuration {
    status = "Enabled"
  }
}

# ------------------------------------------------------------------------------
# S3 Server-Side Encryption (KMS Customer Managed Key or AES256)
# ------------------------------------------------------------------------------
resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  bucket = aws_s3_bucket.raw_events.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn != null ? "aws:kms" : "AES256"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = var.kms_key_arn != null ? true : false
  }
}

# ------------------------------------------------------------------------------
# S3 Bucket Policy: Enforce TLS 1.2+ in Transit (Zero-Trust Security)
# ------------------------------------------------------------------------------
resource "aws_s3_bucket_policy" "enforce_tls" {
  bucket = aws_s3_bucket.raw_events.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "EnforceTLSRequestsOnly"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.raw_events.arn,
          "${aws_s3_bucket.raw_events.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}


# ------------------------------------------------------------------------------
# S3 Lifecycle Rules: Transition to Glacier Cold Storage & Auto-Expiration
# ------------------------------------------------------------------------------
resource "aws_s3_bucket_lifecycle_configuration" "lifecycle" {
  bucket = aws_s3_bucket.raw_events.id

  rule {
    id     = "archive-and-expire-raw-events"
    status = "Enabled"

    filter {
      prefix = "events/"
    }

    transition {
      days          = var.glacier_transition_days
      storage_class = "GLACIER"
    }

    expiration {
      days = var.expiration_days
    }
  }
}
