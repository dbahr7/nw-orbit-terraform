output "instance_id" {
  value       = aws_instance.myorbit.id
  description = "EC2 instance ID. Use with `aws ssm start-session --target <id>` to connect."
}

output "private_ip" {
  value       = aws_instance.myorbit.private_ip
  description = "Private IP for reference (host is not public — reached via ALB)."
}

output "cert_validation_records" {
  value = {
    for opt in aws_acm_certificate.myorbit.domain_validation_options :
    opt.domain_name => {
      name  = opt.resource_record_name
      type  = opt.resource_record_type
      value = opt.resource_record_value
    }
  }
  description = "DNS validation records to add to the corresponding Cloudflare zone."
}
