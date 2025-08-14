resource "aws_s3_bucket" "app_data" {
  count = local.s3_enabled ? 1 : 0

  bucket = "${var.project_name}-${local.env_type}-app-data-${random_string.bucket_suffix[0].result}"

  tags = merge(local.common_tags, {
    Name        = "${var.project_name}-${local.env_type}-app-data"
    Purpose     = "Application data storage"
    Environment = local.env_type
  })
}

resource "random_string" "bucket_suffix" {
  count = local.s3_enabled ? 1 : 0

  length  = 8
  special = false
  upper   = false
}

resource "aws_s3_bucket_versioning" "app_data" {
  count = local.s3_enabled ? 1 : 0

  bucket = aws_s3_bucket.app_data[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app_data" {
  count = local.s3_enabled ? 1 : 0

  bucket = aws_s3_bucket.app_data[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "app_data" {
  count = local.s3_enabled ? 1 : 0

  bucket = aws_s3_bucket.app_data[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "app_data" {
  count = local.s3_enabled ? 1 : 0

  bucket = aws_s3_bucket.app_data[0].id

  rule {
    id     = "delete_old_versions"
    status = "Enabled"

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }

  rule {
    id     = "transition_to_ia"
    status = "Enabled"

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 60
      storage_class = "GLACIER"
    }
  }
}