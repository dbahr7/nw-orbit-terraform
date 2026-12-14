variable "application" {
  type        = string
  description = "Application name, e.g. nw-orbit"
}

variable "environment" {
  type        = string
  description = "Environment name, e.g. production-us, development-us"
}

variable "vpc_name" {
  type        = string
  description = "Name tag of the VPC to place the instance in"
}

variable "parameter_store_prefix" {
  type        = string
  description = "SSM Parameter Store prefix used to populate machine-level env vars at boot"
}

variable "bucket_name" {
  type        = string
  description = "Primary S3 bucket the instance role is granted access to"
}

variable "docvault_bucket_name" {
  type        = string
  description = "DocVault S3 bucket the instance role is granted access to"
}

variable "target_groups" {
  type = map(object({
    hostname                      = string
    additional_listener_hostnames = optional(list(string), [])
    attach_certificate = optional(object({
      domain_name       = string
      alternative_names = optional(list(string), [])
    }))
    priority = number
  }))
  description = "Target groups to attach to the HTTPS listener of the 'web' ALB, which must be provisioned elsewhere"
}

variable "ami" {
  type        = string
  description = "AMI ID for the Windows Server EC2 instance"
}

variable "instance_type" {
  type        = string
  default     = "t3.xlarge"
  description = "EC2 instance type"
}

variable "public_key" {
  type        = string
  description = "RSA public key used to create the EC2 keypair for this instance. Retrieve the password via `aws ec2 get-password-data --instance-id <id> --priv-launch-key <private-key-file>`. Use the same private key for microservices ec2 from 1Password."
}
