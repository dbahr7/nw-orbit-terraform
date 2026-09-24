output "sg_id" {
  value       = aws_security_group.rds_sg.id
  description = "The ID of the SG for provisioned RDS cluster"
}

output "host" {
  value       = aws_db_instance.mssql.address
  description = "Host address of the mssql instance"
}

output "tde_kms_key_arn" {
  value       = var.tde_enabled ? aws_kms_key.tde[0].arn : null
  description = "ARN of the KMS key for TDE certificate import (use as @kms_password_key_arn in rds_restore_tde_certificate). Null when tde_enabled is false."
}
