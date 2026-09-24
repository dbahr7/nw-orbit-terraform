
data "aws_iam_policy_document" "backup_restore" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "backup_restore" {
  name = "${var.instance_name}-sql-server-backup-restore"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid = "BucketAccess"
          Action = [
            "s3:GetObject",
            "s3:PutObject",
            "s3:AbortMultipartUpload",
            "s3:ListMultipartUploadParts",
            "s3:ListBucket",
            "s3:GetBucketLocation",
            "s3:GetBucketAcl" # required by RDS for TDE certificate import
          ]
          Effect = "Allow"
          Resource = [
            "arn:aws:s3:::${var.bucket_name}/*",
            "arn:aws:s3:::${var.bucket_name}"
          ]
        }
      ],
      var.tde_enabled ? [
        {
          Sid      = "TdeKmsAccess"
          Action   = ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"]
          Effect   = "Allow"
          Resource = aws_kms_key.tde[0].arn
        }
      ] : []
    )
  })
}

resource "aws_iam_role" "backup_restore" {
  name               = "${var.instance_name}-backup-restore"
  path               = "/rds/${var.instance_name}-backup-restore/"
  assume_role_policy = data.aws_iam_policy_document.backup_restore.json
}

resource "aws_iam_role_policy_attachments_exclusive" "backup_restore" {
  role_name   = aws_iam_role.backup_restore.name
  policy_arns = [aws_iam_policy.backup_restore.arn]
}

# ---------- TDE: KMS key for certificate import -------------------------------
# We need a KMS key to encrypt/decrypt the password of the certificate's private key.
# See these docs for how the process works and its prerequisites
# - https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/TDE.BackupRestoreRDS.html
# - https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/TDE.BackupRestoreOnPrem.html

resource "aws_kms_key" "tde" {
  count                   = var.tde_enabled ? 1 : 0
  description             = "${var.instance_name} SQL Server TDE certificate password key"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  # Deleting this key would make any backup that depends on it unrestorable.
  lifecycle {
    prevent_destroy = true
  }

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AccountRoot"
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "RdsRoleKeyAdministrator"
        Effect    = "Allow"
        Principal = { AWS = aws_iam_role.backup_restore.arn }
        Action = [
          "kms:Create*", "kms:Describe*", "kms:Enable*", "kms:List*", "kms:Put*",
          "kms:Update*", "kms:Revoke*", "kms:Disable*", "kms:Get*", "kms:Delete*",
          "kms:TagResource", "kms:UntagResource", "kms:ScheduleKeyDeletion", "kms:CancelKeyDeletion"
        ]
        Resource = "*"
      },
      {
        Sid       = "RdsRoleKeyUser"
        Effect    = "Allow"
        Principal = { AWS = aws_iam_role.backup_restore.arn }
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource  = "*"
      }
    ]
  })
}

resource "aws_kms_alias" "tde" {
  count         = var.tde_enabled ? 1 : 0
  name          = "alias/${var.instance_name}-tde"
  target_key_id = aws_kms_key.tde[0].key_id
}

resource "aws_db_option_group" "mssql" {
  name                     = "${var.instance_name}-option-group"
  option_group_description = "${var.instance_name} option group"
  engine_name              = var.engine
  major_engine_version     = substr(var.engine_version, 0, 5)

  option {
    option_name = "SQLSERVER_BACKUP_RESTORE"

    option_settings {
      name  = "IAM_ROLE_ARN"
      value = aws_iam_role.backup_restore.arn
    }
  }

  dynamic "option" {
    for_each = var.tde_enabled ? [1] : []
    content {
      option_name = "TDE"
    }
  }
}
