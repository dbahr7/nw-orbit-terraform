variable "environment" {
  type        = string
  description = "eg. development, staging, production"
}

variable "application" {
  type        = string
  description = "name of the application"
}

variable "container_insights_enabled" {
  type        = bool
  default     = false
  description = "Enable CloudWatch Container Insights on this ECS cluster."
}
