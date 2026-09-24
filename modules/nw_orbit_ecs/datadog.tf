locals {
  datadog_agent_log_group_name = "/ecs/${var.application}/datadog-agent"
}

# No subscription filter to the DD forwarder, matching datadog-dbm: read these in CloudWatch.
resource "aws_cloudwatch_log_group" "datadog_agent" {
  name              = local.datadog_agent_log_group_name
  retention_in_days = 30
}

# Both services share one log group; log_stream_prefix keeps web and session streams apart.
module "linux_datadog_container" {
  source = "../datadog_container_definition"

  application       = var.application
  environment       = var.environment
  dd_account_name   = var.dd_account_name
  log_region        = var.region
  log_group_name    = aws_cloudwatch_log_group.datadog_agent.name
  log_stream_prefix = "session"
}

module "windows_datadog_container" {
  source = "../datadog_container_definition"

  application       = var.application
  environment       = var.environment
  dd_account_name   = var.dd_account_name
  working_directory = "C:\\"
  log_region        = var.region
  log_group_name    = aws_cloudwatch_log_group.datadog_agent.name
  log_stream_prefix = "web"
}
