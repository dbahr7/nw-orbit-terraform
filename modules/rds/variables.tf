variable "environment" {
  type        = string
  description = "eg. development, staging, production"
}

variable "purpose" {
  type        = string
  default     = "main"
  description = "purpose of the RDS instance eg. main, scrubber, management"
}

variable "parameter_store_prefix" {
  type        = string
  description = "the prefix for parameters that the intended service can access"
}

variable "vpc_name" {
  type        = string
  description = "name of the VPC to place the DB in"
}

variable "engine" {
  type        = string
  default     = "sqlserver-se"
  description = "Database engine"
}

variable "engine_version" {
  type        = string
  default     = "16.00.4185.3.v1"
  description = "Database version"
}

variable "instance_class" {
  type        = string
  default     = "db.t3.xlarge"
  description = "RDS instance class. Override per environment as needed."
}

variable "instance_name" {
  type        = string
  description = "name of RDS instance"
}

variable "db_username" {
  type        = string
  description = "master username"
}

variable "ca_cert_identifier" {
  type        = string
  default     = "rds-ca-ecc384-g1"
  description = "TLS CA certificate identifier for RDS connections. Default uses the 100-year ECC384 cert."
}

variable "storage" {
  type        = number
  default     = 50
  description = "DB storage size in GB"
  validation {
    condition     = var.storage >= 20
    error_message = "storage must be ≥ 20 GB."
  }
}

variable "monitoring_interval" {
  type        = number
  default     = 0
  description = "Set to 0 to disable. Valid Values: 0, 1, 5, 10, 15, 30, 60."
  validation {
    condition     = contains([0, 1, 5, 10, 15, 30, 60], var.monitoring_interval)
    error_message = "monitoring_interval must be one of 0/1/5/10/15/30/60."
  }
}


variable "iops" {
  type        = number
  default     = null
  description = <<EOF
Provisioned IOPS for the gp3 volume. When null (the default), the volume uses
the gp3 baseline of 3000 IOPS.
https://docs.aws.amazon.com/ebs/latest/userguide/general-purpose.html#gp3-performance

Note: RDS only permits provisioning above the baseline once the volume is over
the gp3 size floor, so small instances must leave this null.
EOF
}

variable "storage_throughput" {
  type        = number
  default     = null
  description = <<EOF
Provisioned storage throughput in MiB/s for the gp3 volume. When null (the
default), the volume uses the gp3 baseline of 125 MiB/s. Subject to the same
volume-size floor as `iops`.
https://docs.aws.amazon.com/ebs/latest/userguide/general-purpose.html#gp3-performance
EOF
}

variable "apply_immediately" {
  type        = bool
  default     = false
  description = "Safeguard against accidental modifications."
}

variable "bucket_name" {
  type        = string
  description = "Name of the bucket where native MS SQL backups are stored"
}

variable "max_allocated_storage" {
  type        = number
  default     = 0
  description = "Maximum storage in GB for autoscaling. Set to 0 to disable. Recommended to enable for production."
}

variable "enabled_cloudwatch_logs_exports" {
  type        = list(string)
  default     = []
  description = "RDS log types to export to CloudWatch. For SQL Server engines, valid values are \"error\" and \"agent\"."
  validation {
    condition     = alltrue([for t in var.enabled_cloudwatch_logs_exports : contains(["error", "agent"], t)])
    error_message = "For SQL Server engines, valid enabled_cloudwatch_logs_exports values are \"error\" and \"agent\"."
  }
}

variable "rds_log_retention_days" {
  type        = number
  default     = 30
  description = "Retention in days for the CloudWatch log groups created for enabled_cloudwatch_logs_exports."
}

variable "datadog_log_forwarder_lambda" {
  type        = string
  default     = null
  description = "Name of the Datadog forwarder Lambda function. When set together with a non-empty enabled_cloudwatch_logs_exports, the RDS log groups will be subscribed to this Lambda. Set to null (default) to skip Datadog forwarding."
}

variable "tde_enabled" {
  type        = bool
  default     = false
  description = "Add the TRANSPARENT_DATA_ENCRYPTION (TDE) option and a customer-managed KMS key used for TDE certificate import. PERMANENT: once applied, AWS does not allow the TDE option to be removed from the option group."
}

variable "multi_az" {
  type        = bool
  default     = null
  description = "Override Multi-AZ for this instance. Leave null to use the default: enabled for production environments, disabled otherwise."
}
