# =============================================================================
# Legacy MyOrbit app on EC2 for support functions not available in orbitplatform.
#
# Standalone Windows Server EC2 hosting an older version of the Orbit web app,
# used by a small number of support people. Publicly accessible via the
# hostname passed in var.hostname, routed through the shared web ALB.
#
# ---------- Data lookup for existing infrastructure --------------------------

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

data "aws_vpc" "main" {
  tags = {
    Name = var.vpc_name
  }
}

data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }
  tags = {
    Tier = "private-compute"
  }
}

data "aws_security_group" "alb" {
  name   = "${var.application}-alb"
  vpc_id = data.aws_vpc.main.id
}

data "aws_security_group" "rds" {
  name   = "${var.application}-${var.environment}-main-rds"
  vpc_id = data.aws_vpc.main.id
}

data "aws_security_group" "valkey" {
  name   = "${var.application}-${var.environment}-main-valkey"
  vpc_id = data.aws_vpc.main.id
}

data "aws_lb" "web" {
  name = "${var.application}-web"
}

data "aws_lb_listener" "web_443" {
  load_balancer_arn = data.aws_lb.web.arn
  port              = 443
}

# ---------- Security group + cross-SG ingress rules ---------------------------
resource "aws_security_group" "myorbit" {
  name        = "${var.application}-myorbit-sg"
  description = "Legacy myorbit EC2"
  vpc_id      = data.aws_vpc.main.id
}

resource "aws_vpc_security_group_ingress_rule" "myorbit_from_alb" {
  security_group_id            = aws_security_group.myorbit.id
  description                  = "HTTP from web ALB"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = data.aws_security_group.alb.id
}

resource "aws_vpc_security_group_egress_rule" "alb_to_myorbit_80" {
  security_group_id = data.aws_security_group.alb.id
  description       = "myorbit host port access"

  referenced_security_group_id = aws_security_group.myorbit.id
  from_port                    = 80
  ip_protocol                  = "tcp"
  to_port                      = 80
}

resource "aws_vpc_security_group_egress_rule" "myorbit_all_egress" {
  security_group_id = aws_security_group.myorbit.id
  description       = "Egress to anywhere (SSM, external services, etc.)"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_myorbit" {
  security_group_id            = data.aws_security_group.rds.id
  description                  = "MSSQL from myorbit"
  ip_protocol                  = "tcp"
  from_port                    = 1433
  to_port                      = 1433
  referenced_security_group_id = aws_security_group.myorbit.id
}

resource "aws_vpc_security_group_ingress_rule" "valkey_from_myorbit" {
  security_group_id            = data.aws_security_group.valkey.id
  description                  = "Valkey from myorbit"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = aws_security_group.myorbit.id
}

# ---------- IAM role, policy, instance profile --------------------------------
data "aws_iam_policy_document" "myorbit_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "myorbit" {
  name               = "${var.application}-myorbit-role"
  assume_role_policy = data.aws_iam_policy_document.myorbit_assume.json
}

resource "aws_iam_role_policy" "myorbit" {
  name = "${var.application}-myorbit-policy"
  role = aws_iam_role.myorbit.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "BucketAccess"
        Effect = "Allow"
        Action = [
          "s3:GetBucketLocation",
          "s3:ListBucket",
          "s3:GetObject",
          "s3:GetObjectAttributes",
          "s3:PutObject",
          "s3:ListMultipartUploadParts",
          "s3:AbortMultipartUpload",
          "s3:DeleteObject",
        ]
        Resource = [
          "arn:aws:s3:::${var.bucket_name}",
          "arn:aws:s3:::${var.bucket_name}/*",
          "arn:aws:s3:::${var.docvault_bucket_name}",
          "arn:aws:s3:::${var.docvault_bucket_name}/*",
        ]
      },
      {
        Sid    = "SSMParameterRead"
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath",
        ]
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter${var.parameter_store_prefix}*",
          "arn:aws:ssm:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:parameter/COMMON/*",
        ]
      },
      {
        Sid      = "KMSDecryptForSSMSecureStrings"
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      },
      {
        Sid      = "DescribeEC2Tags"
        Effect   = "Allow"
        Action   = ["ec2:DescribeTags"]
        Resource = "*"
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "myorbit_ssm_managed_instance_core" {
  role       = aws_iam_role.myorbit.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "myorbit" {
  name = "${var.application}-myorbit-profile"
  role = aws_iam_role.myorbit.name
}

# ---------- EC2 keypair (for Administrator password retrieval) ---------------
# AWS encrypts the auto-generated Administrator password. Retrieve the password with:
#   aws ec2 get-password-data --instance-id <id> --priv-launch-key <pem-file>
resource "aws_key_pair" "myorbit" {
  key_name   = "${var.application}-${var.environment}-myorbit"
  public_key = var.public_key
}

# ---------- EC2 instance ------------------------------------------------------
resource "aws_instance" "myorbit" {
  ami                    = var.ami
  instance_type          = var.instance_type
  iam_instance_profile   = aws_iam_instance_profile.myorbit.name
  vpc_security_group_ids = [aws_security_group.myorbit.id]
  subnet_id              = sort(data.aws_subnets.private.ids)[0]
  key_name               = aws_key_pair.myorbit.key_name

  # Pull SSM parameters at boot same pattern as microservices_ec2.
  user_data = <<-EOF
    Get-SSMParametersByPath -Path "${var.parameter_store_prefix}" -WithDecryption $true |
    ForEach-Object {
      $envKey = ($_.Name -split "/")[-1]
      $envValue = $_.Value

      [Environment]::SetEnvironmentVariable($envKey, $envValue, "Machine")
    }
  EOF

  # IMDSv2 only — closes checkov CKV_AWS_79
  metadata_options {
    http_tokens   = "required"
    http_endpoint = "enabled"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 100
  }

  tags = {
    Name = "${var.application}-myorbit-app"
  }
}

# ---------- ALB target group + attachment + listener rule ---------------------

locals {
  target_groups_with_certificate = { for k, v in var.target_groups : k => v if v.attach_certificate != null }
}

resource "aws_lb_target_group" "main" {
  for_each = var.target_groups

  name        = "${var.application}-${each.key}-tg"
  vpc_id      = data.aws_vpc.main.id
  port        = 80
  protocol    = "HTTP"
  target_type = "instance"

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 5
  }
}

resource "aws_lb_target_group_attachment" "main" {
  for_each = var.target_groups

  target_group_arn = aws_lb_target_group.main[each.key].arn
  target_id        = aws_instance.myorbit.id
  port             = 80
}

resource "aws_lb_listener_rule" "main" {
  for_each = var.target_groups

  listener_arn = data.aws_lb_listener.web_443.arn
  priority     = each.value.priority

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main[each.key].arn
  }

  condition {
    host_header {
      values = concat([each.value.hostname], each.value.additional_listener_hostnames)
    }
  }
}

# ---------- ACM certificate + listener attachment -----------------------------
# DNS validation records must be added MANUALLY to the corresponding Cloudflare zone
# after apply. No aws_acm_certificate_validation resource — that would block apply on
# a manual step.
resource "aws_acm_certificate" "main" {
  for_each = local.target_groups_with_certificate

  domain_name               = each.value.attach_certificate.domain_name
  subject_alternative_names = each.value.attach_certificate.alternative_names
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = each.value.attach_certificate.domain_name
  }
}

resource "aws_lb_listener_certificate" "main" {
  for_each = local.target_groups_with_certificate

  listener_arn    = data.aws_lb_listener.web_443.arn
  certificate_arn = aws_acm_certificate.main[each.key].arn
}
