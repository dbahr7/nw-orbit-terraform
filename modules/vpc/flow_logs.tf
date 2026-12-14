# VPC Flow Logs
#
# REJECT traffic → CloudWatch Logs (low volume, security-relevant, easy to query)
# ALL traffic    → S3 (full audit trail, cheap storage, queryable via Athena)

# ---------- S3 bucket for the ALL-traffic log ---------------------------------

resource "aws_s3_bucket" "flow_logs" {
  # checkov:skip=CKV_AWS_18: "Ensure the S3 bucket has access logging enabled" This is an internal log-sink bucket. Access logging on a log bucket creates infinite recursion (a log of a log).
  # checkov:skip=CKV_AWS_144: "Ensure that S3 bucket has cross-region replication enabled" We're fine with the level of durability guaranteed by a non-replicated S3 bucket and Glacier.
  # checkov:skip=CKV_AWS_145: "Ensure that S3 buckets are encrypted with KMS by default" Logs will be encrypted with AWS-managed key. Customer-managed CMK migration is a planned follow-up.
  # checkov:skip=CKV_AWS_21: "Ensure all data stored in the S3 bucket have versioning enabled" Append-only log sink: Flow Logs only writes new objects and never overwrites, so versioning would add cost without protecting anything.
  # checkov:skip=CKV2_AWS_62: "Ensure S3 buckets should have event notifications enabled" Nothing consumes object events from this bucket; logs are queried on demand with Athena.

  count  = var.flow_logs_enabled ? 1 : 0
  bucket = "${var.application}-${var.environment}-flow-logs"
}

resource "aws_s3_bucket_public_access_block" "flow_logs" {
  count  = var.flow_logs_enabled ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "flow_logs" {
  count  = var.flow_logs_enabled ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "flow_logs" {
  count  = var.flow_logs_enabled ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 lifecycle for the ALL-traffic Flow Logs bucket. The REJECT log group in
# CloudWatch handles short-term security alerting; this is the long-term
# copy for Athena queries and forensics.
resource "aws_s3_bucket_lifecycle_configuration" "flow_logs" {
  count  = var.flow_logs_enabled ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  rule {
    id     = "flow-logs-tiering"
    status = "Enabled"

    # An empty `filter` attribute matches all objects
    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    transition {
      days          = var.flow_logs_retention.s3_glacier_ir_after_days
      storage_class = "GLACIER_IR"
    }

    dynamic "expiration" {
      for_each = var.flow_logs_retention.s3_expire_after_days > 0 ? [1] : []
      content {
        days = var.flow_logs_retention.s3_expire_after_days
      }
    }
  }
}

# ---------- CloudWatch log group for the REJECT log ---------------------------

resource "aws_cloudwatch_log_group" "flow_logs_reject" {
  # checkov:skip=CKV_AWS_158: "Ensure that CloudWatch Log Group is encrypted by KMS" Encrypted with AWS-managed key. CMK migration is a planned follow-up.
  # checkov:skip=CKV_AWS_338: "Ensure CloudWatch log groups retains logs for at least 1 year" CW is for short-term search/alarm; S3 holds logs long-term.

  count             = var.flow_logs_enabled ? 1 : 0
  name              = "/aws/vpc-flow-logs/${var.application}-${var.environment}-reject"
  retention_in_days = var.flow_logs_retention.cloudwatch_retention_days
}

# ---------- IAM role that VPC Flow Logs assumes to write to CloudWatch --------

data "aws_iam_policy_document" "flow_logs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "flow_logs_cloudwatch" {
  count              = var.flow_logs_enabled ? 1 : 0
  name               = "${var.application}-${var.environment}-vpc-flow-logs-cw"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume_role.json
}

data "aws_iam_policy_document" "flow_logs_cloudwatch" {
  count = var.flow_logs_enabled ? 1 : 0
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow_logs_reject[0].arn}:*"]
  }
}

resource "aws_iam_role_policy" "flow_logs_cloudwatch" {
  count  = var.flow_logs_enabled ? 1 : 0
  name   = "${var.application}-${var.environment}-vpc-flow-logs-cw"
  role   = aws_iam_role.flow_logs_cloudwatch[0].id
  policy = data.aws_iam_policy_document.flow_logs_cloudwatch[0].json
}

# ---------- The two Flow Log resources ----------------------------------------

resource "aws_flow_log" "reject" {
  count           = var.flow_logs_enabled ? 1 : 0
  vpc_id          = aws_vpc.main.id
  traffic_type    = "REJECT"
  log_destination = aws_cloudwatch_log_group.flow_logs_reject[0].arn
  iam_role_arn    = aws_iam_role.flow_logs_cloudwatch[0].arn

  tags = {
    Name = "${var.application}-${var.environment}-flow-logs-reject"
  }
}

resource "aws_flow_log" "all" {
  count                = var.flow_logs_enabled ? 1 : 0
  vpc_id               = aws_vpc.main.id
  traffic_type         = "ALL"
  log_destination_type = "s3"
  log_destination      = aws_s3_bucket.flow_logs[0].arn

  tags = {
    Name = "${var.application}-${var.environment}-flow-logs-all"
  }
}
