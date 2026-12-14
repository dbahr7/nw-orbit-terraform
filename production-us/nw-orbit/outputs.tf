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
  description = "DNS validation records to add to the myorbit.example.com Cloudflare zone."
}

output "myorbit_cname_target" {
  value       = module.myorbit.cname_target
  description = "The CNAME target in Cloudflare for myorbit.example.com, www.myorbit.example.com, api.orbitos.example.com and their canary.* test names. Records MUST be proxied (orange cloud); the ALB SG only allows Cloudflare ranges."
}

output "apex_orbitos_cert_validation_records" {
  value = {
    for opt in aws_acm_certificate.apex_orbitos.domain_validation_options :
    opt.domain_name => {
      name  = opt.resource_record_name
      type  = opt.resource_record_type
      value = opt.resource_record_value
    }
  }
  description = "DNS validation record to add to the orbitos.example.com Cloudflare zone for the orbitos.example.com + *.orbitos.example.com certificate. ONE record — ACM shares the validation CNAME between an apex and its wildcard."
}

output "apex_orbitos_cname_target" {
  value       = data.aws_lb.web_alb_for_orbitos.dns_name
  description = "CNAME target in Cloudflare for orbitos.example.com and www.orbitos.example.com. Both records MUST be proxied (orange cloud); the ALB SG only admits Cloudflare ranges."
}
