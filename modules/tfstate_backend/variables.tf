variable "force_destroy" {
  type        = bool
  description = "A boolean that indicates the S3 bucket can be destroyed even if it contains objects. These objects are not recoverable"
  default     = false
}

variable "terraform_version" {
  type        = string
  description = "Minimum Terraform version written to the generated backend.tf as required_version (rendered as \">= <value>\"). 1.10.0 covers moved blocks and S3 use_lockfile."
  default     = "1.10.0"
}

variable "namespace" {
  type        = string
  description = "namespace to pass to the terraform_state_backend module"
  default     = "nw-orbit"
}

variable "environment" {
  type        = string
  description = "environment to pass to the terraform_state_backend module, eg. development, staging, production"
}

variable "name" {
  type        = string
  description = "name to pass to the terraform_state_backend module, eg. rds, iam, ecs_cluster"
}
