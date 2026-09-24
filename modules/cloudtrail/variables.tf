variable "application" {
  type        = string
  description = "Application name eg. nw-orbit"
}

variable "environment" {
  type        = string
  description = "eg. development-us, production-us, production-uk"
}

variable "data_event_bucket_arns" {
  type        = list(string)
  default     = []
  description = "S3 bucket ARNs whose object-level data events (reads AND writes) should be captured by CloudTrail."
}

variable "retention" {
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
Configure retention periods of CloudTrail events stored in CloudWatch and S3.

- cloudwatch_retention_days: Retention for CloudWatch log group. Set to 0 to disable sending events to CloudWatch.
- s3_glacier_ir_after_days: Transition logs in S3 from Standard storage class to Glacier Instant Retrieval.
- s3_expire_after_days: Expire logs in S3. Set to 0 to skip expiration (retain indefinitely).
EOF
}
