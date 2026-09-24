variable "application" {
  type        = string
  description = "eg. nw-orbit, impact-platform, etc"
}
variable "environment" {
  type        = string
  description = "eg. development, staging, production"
}

variable "region" {
  type        = string
  description = "AWS region. eg. us-west-2, eu-west-1"
}

variable "purpose" {
  type        = string
  default     = "main"
  description = "purpose of the VPC eg. main, scrubber, management"
}

variable "flow_logs_enabled" {
  type        = bool
  description = "Enable VPC Flow Logs (REJECT to CloudWatch, ALL to S3)"
  default     = false
}

variable "flow_logs_retention" {
  type = object({
    cloudwatch_retention_days = number
    s3_glacier_ir_after_days  = number
    s3_expire_after_days      = number
  })
  default = {
    cloudwatch_retention_days = 30
    s3_glacier_ir_after_days  = 90
    s3_expire_after_days      = 400
  }
  description = <<EOF
Configure retention periods of flow logs.

- cloudwatch_retention_days: Retention for CloudWatch log group.
- s3_glacier_ir_after_days: Transition logs in S3 from Standard storage class to Glacier Instant Retrieval.
- s3_expire_after_days: Expire logs in S3. Set to 0 to skip expiration (retain indefinitely).
EOF
}
