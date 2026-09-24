data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

# Password is managed outside of TF
data "aws_ssm_parameter" "db_password" {
  name = "${var.parameter_store_prefix}MSSQL_PWD"
}

resource "aws_ssm_parameter" "db_username" {
  name  = "${var.parameter_store_prefix}USER"
  type  = "String"
  value = var.db_username
}

resource "aws_ssm_parameter" "cluster_writer_endpoint" {
  name  = "${var.parameter_store_prefix}MSSQL_HOST"
  type  = "String"
  value = aws_db_instance.mssql.address
}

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

  filter {
    name   = "tag:Tier"
    values = ["private-data"]
  }

  lifecycle {
    postcondition {
      condition     = length(self.ids) >= 3
      error_message = "There should be at least 3 private-data subnets"
    }
  }
}

resource "aws_db_subnet_group" "db_subnet_group" {
  name       = "${var.instance_name}-${var.purpose}"
  subnet_ids = data.aws_subnets.private.ids
}

resource "aws_security_group" "rds_sg" {
  name        = "${var.instance_name}-${var.purpose}-rds"
  description = "${var.instance_name} ${var.purpose} security group"
  vpc_id      = data.aws_vpc.main.id
}

data "aws_iam_policy_document" "enhanced_monitoring" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["monitoring.rds.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "enhanced_monitoring" {
  count = var.monitoring_interval > 0 ? 1 : 0
  name  = "${var.instance_name}-rds-enhanced-monitoring"

  assume_role_policy = data.aws_iam_policy_document.enhanced_monitoring.json
}

resource "aws_iam_role_policy_attachment" "enhanced_monitoring" {
  count      = var.monitoring_interval > 0 ? 1 : 0
  role       = aws_iam_role.enhanced_monitoring[0].name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

resource "aws_db_instance" "mssql" {
  identifier = var.instance_name
  username   = var.db_username
  password   = data.aws_ssm_parameter.db_password.value

  allocated_storage     = var.storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  iops               = var.iops
  storage_throughput = var.storage_throughput

  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class
  license_model  = "license-included"

  maintenance_window          = "Sat:08:00-Sat:08:45"
  allow_major_version_upgrade = false
  apply_immediately           = var.apply_immediately
  deletion_protection         = true

  backup_retention_period = strcontains(var.environment, "production") ? 35 : 7
  backup_window           = "07:00-07:45"
  copy_tags_to_snapshot   = true
  skip_final_snapshot     = true

  database_insights_mode       = "standard"
  performance_insights_enabled = true
  monitoring_interval          = var.monitoring_interval
  monitoring_role_arn          = var.monitoring_interval > 0 ? aws_iam_role.enhanced_monitoring[0].arn : null

  multi_az               = coalesce(var.multi_az, strcontains(var.environment, "production"))
  db_subnet_group_name   = aws_db_subnet_group.db_subnet_group.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  publicly_accessible    = false
  ca_cert_identifier     = var.ca_cert_identifier
  option_group_name      = aws_db_option_group.mssql.name

  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports

  depends_on = [
    aws_iam_role_policy_attachment.enhanced_monitoring,
    aws_cloudwatch_log_group.rds_logs,
  ]
}

# ---------- CloudWatch log groups for RDS engine log exports ------------------
#
# RDS auto-creates these log groups on first use with never-expire retention.
# Declaring them explicitly lets us pin retention and gives us a known ARN to
# attach subscription filters to immediately, instead of racing RDS's lazy
# creation.

resource "aws_cloudwatch_log_group" "rds_logs" {
  # checkov:skip=CKV_AWS_158: CMK migration is a planned follow-up.
  # checkov:skip=CKV_AWS_338: CloudWatch retention is 30 days by design; Datadog is the long-term store via the subscription filter below.

  for_each          = toset(var.enabled_cloudwatch_logs_exports)
  name              = "/aws/rds/instance/${var.instance_name}/${each.value}"
  retention_in_days = var.rds_log_retention_days
}

# ---------- Datadog forwarder subscription for each RDS log group -------------
#
# Gated on datadog_log_forwarder_lambda being set. The Lambda itself is
# provisioned outside Terraform per env; we just add invoke permission and a
# subscription filter per log group.

resource "aws_lambda_permission" "rds_logs_datadog" {
  for_each      = var.datadog_log_forwarder_lambda != null ? toset(var.enabled_cloudwatch_logs_exports) : toset([])
  statement_id  = "AllowCloudWatchLogsInvokeDatadog-rds-${each.value}"
  action        = "lambda:InvokeFunction"
  function_name = var.datadog_log_forwarder_lambda
  principal     = "logs.amazonaws.com"
  source_arn    = aws_cloudwatch_log_group.rds_logs[each.value].arn
}

resource "aws_cloudwatch_log_subscription_filter" "rds_logs_datadog" {
  for_each        = var.datadog_log_forwarder_lambda != null ? toset(var.enabled_cloudwatch_logs_exports) : toset([])
  name            = "datadog_log_subscription_filter"
  log_group_name  = aws_cloudwatch_log_group.rds_logs[each.value].name
  filter_pattern  = ""
  destination_arn = "arn:${data.aws_partition.current.partition}:lambda:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:function:${var.datadog_log_forwarder_lambda}"

  depends_on = [aws_lambda_permission.rds_logs_datadog]
}
