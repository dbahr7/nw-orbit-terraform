output "container_definition" {
  description = "Datadog agent sidecar container definition (map) to include in an ECS task definition's container_definitions."
  value = merge({
    name      = "datadog-agent"
    image     = "public.ecr.aws/datadog/agent:latest"
    essential = var.essential
    secrets = [
      {
        name      = "DD_API_KEY"
        valueFrom = "/COMMON/DD_API_KEY"
      }
    ],
    environment = [
      {
        name  = "ECS_FARGATE"
        value = "true"
      },
      {
        name  = "DD_APM_ENABLED"
        value = "true"
      },
      {
        name  = "DD_PROFILING_ENABLED"
        value = "true"
      },
      {
        name  = "DD_TAGS"
        value = "account_name:${var.dd_account_name}"
      },
      {
        name  = "DD_SERVICE"
        value = var.application
      },
      {
        name  = "DD_ENV"
        value = var.environment
      }
    ],
    workingDirectory = var.working_directory
    healthCheck = {
      retries     = var.health_check_retries
      command     = ["CMD-SHELL", "agent health"]
      timeout     = var.health_check_timeout
      interval    = 30
      startPeriod = var.health_check_start_period
    }
    }, var.log_group_name == null ? {} : {
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = var.log_group_name
        awslogs-region        = var.log_region
        awslogs-stream-prefix = var.log_stream_prefix
      }
    }
  })
}
