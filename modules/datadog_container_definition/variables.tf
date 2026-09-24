variable "environment" {
  type        = string
  description = "eg. development, staging, production"
}

variable "application" {
  type        = string
  description = "name of the application"
}

variable "dd_account_name" {
  type        = string
  description = "The 'account_name' to pass to DD_TAGS"
}

variable "working_directory" {
  type        = string
  default     = null
  description = "Working directory for the container. Must be set to C:\\ for windows containers"
}

variable "essential" {
  type        = bool
  default     = true
  description = "If set to false, the caller must keep at least one other container essential, or ECS will reject the task definition."
}

variable "log_region" {
  type        = string
  default     = null
  description = "Region for the awslogs driver. Required when log_group_name is set."
}

variable "log_group_name" {
  type        = string
  default     = null
  description = <<-EOT
    CloudWatch Logs group for the agent's own stdout. When null, no logConfiguration is emitted and
    the agent logs nowhere, which makes a failing `agent health` check completely silent.
  EOT
}

variable "log_stream_prefix" {
  type        = string
  default     = "ecs"
  description = "awslogs stream prefix. Set per calling service so several services can share one log group."
}

variable "health_check_timeout" {
  type        = number
  default     = 20
  description = "Seconds the `agent health` exec may take before the check counts as failed."
}

variable "health_check_retries" {
  type        = number
  default     = 3
  description = "Consecutive failed checks before ECS marks the container unhealthy."
}

variable "health_check_start_period" {
  type        = number
  default     = 240
  description = "Grace period after container start during which failed checks do not count."
}
