output "myorbit_instance_id" {
  value       = module.myorbit.instance_id
  description = "EC2 instance ID for the myorbit host. Use with `aws ssm start-session --target <id>` to connect."
}

output "myorbit_private_ip" {
  value       = module.myorbit.private_ip
  description = "Private IP of the myorbit host (reached via ALB — not directly reachable)."
}

output "myorbit_cert_validation_records" {
  value       = module.myorbit.cert_validation_records
  description = "DNS validation records to add to the nwdev.example.com Cloudflare zone."
}
