# vpc module

Terraform module to provision VPC resources needed in the AWS account.

## Flow Logs

Enable `flow_logs_enabled` to send REJECT traffic to CloudWatch (low volume, security-relevant), and ALL traffic to S3 (full auditability without having to pay for CloudWatch, queryable via Athena).
