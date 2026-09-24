locals {
  cloudwatch_logs_enabled = var.retention.cloudwatch_retention_days > 0
}

resource "aws_s3_bucket" "main" {
  # checkov:skip=CKV_AWS_18: "Ensure the S3 bucket has access logging enabled" This is an internal log-sink bucket. Access logging on a log bucket creates infinite recursion (a log of a log).
  # checkov:skip=CKV_AWS_144: "Ensure that S3 bucket has cross-region replication enabled" We're fine with the level of durability guaranteed by a non-replicated S3 bucket and Glacier.
  # checkov:skip=CKV_AWS_145: "Ensure that S3 buckets are encrypted with KMS by default" Logs will be encrypted with AWS-managed key. Customer-managed CMK migration is a planned follow-up.

  bucket        = "${var.application}-${var.environment}-cloudtrail"
  force_destroy = false
}

resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Bucket policy allowing CloudTrail service to write logs
data "aws_iam_policy_document" "cloudtrail_s3" {
  statement {
    sid    = "AWSCloudTrailAclCheck"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:GetBucketAcl"]
    resources = [aws_s3_bucket.main.arn]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:cloudtrail:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:trail/${var.application}-${var.environment}"]
    }
  }

  statement {
    sid    = "AWSCloudTrailWrite"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.main.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:cloudtrail:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:trail/${var.application}-${var.environment}"]
    }
  }
}

resource "aws_s3_bucket_policy" "cloudtrail_s3" {
  bucket = aws_s3_bucket.main.id
  policy = data.aws_iam_policy_document.cloudtrail_s3.json
}

# Optional: mirror CloudTrail to a CloudWatch log group for real-time querying.
# Set cloudtrail_log_retention_days = 0 to skip this mirror.
resource "aws_cloudwatch_log_group" "main" {
  # checkov:skip=CKV_AWS_158: "Ensure that CloudWatch Log Group is encrypted by KMS" Logs will be encrypted with AWS-managed key. CMK migration is a planned follow-up.
  # checkov:skip=CKV_AWS_338: "Ensure CloudWatch log groups retains logs for at least 1 year" CloudWatch is for short-term search/alarm surface; S3 holds the long-term audit trail.  

  count             = local.cloudwatch_logs_enabled ? 1 : 0
  name              = "/aws/cloudtrail/${var.application}-${var.environment}"
  retention_in_days = var.retention.cloudwatch_retention_days
}

data "aws_iam_policy_document" "cloudtrail_cw_assume_role" {
  count = local.cloudwatch_logs_enabled ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cloudtrail_cw" {
  count = local.cloudwatch_logs_enabled ? 1 : 0

  name               = "${var.application}-${var.environment}-cloudtrail-cw"
  assume_role_policy = data.aws_iam_policy_document.cloudtrail_cw_assume_role[0].json
}

resource "aws_iam_role_policy" "cloudtrail_cw" {
  count = local.cloudwatch_logs_enabled ? 1 : 0
  name  = "${var.application}-${var.environment}-cloudtrail-cw"
  role  = aws_iam_role.cloudtrail_cw[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents",
      ]
      Resource = "${aws_cloudwatch_log_group.main[0].arn}:*"
    }]
  })
}

resource "aws_cloudtrail" "main" {
  name           = "${var.application}-${var.environment}"
  s3_bucket_name = aws_s3_bucket.main.id

  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true

  cloud_watch_logs_group_arn = local.cloudwatch_logs_enabled ? "${aws_cloudwatch_log_group.main[0].arn}:*" : null
  cloud_watch_logs_role_arn  = local.cloudwatch_logs_enabled ? aws_iam_role.cloudtrail_cw[0].arn : null

  # Management events selector (always present when the trail is enabled).
  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  # Scoped data-events selector. Present only when var.data_event_bucket_arns
  # is non-empty. "AWS::S3::Object" values require a trailing slash to capture
  # all objects in the bucket — without it, CloudTrail matches only the exact
  # object key.
  dynamic "event_selector" {
    for_each = length(var.data_event_bucket_arns) > 0 ? [1] : []
    content {
      read_write_type           = "All"
      include_management_events = false

      data_resource {
        type   = "AWS::S3::Object"
        values = [for arn in var.data_event_bucket_arns : "${arn}/"]
      }
    }
  }

  depends_on = [aws_s3_bucket_policy.cloudtrail_s3]

  tags = {
    Name = "${var.application}-${var.environment}-cloudtrail"
  }
}

# S3 lifecycle for the CloudTrail bucket. The CloudWatch mirror handles
# short-term search + alarming; this is the long-term durable audit copy
# for compliance/forensics.
resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    id     = "cloudtrail-tiering"
    status = "Enabled"

    # An empty `filter` attribute matches all objects
    filter {}

    transition {
      days          = var.retention.s3_glacier_ir_after_days
      storage_class = "GLACIER_IR"
    }

    dynamic "expiration" {
      for_each = var.retention.s3_expire_after_days > 0 ? [1] : []
      content {
        days = var.retention.s3_expire_after_days
      }
    }
  }
}
