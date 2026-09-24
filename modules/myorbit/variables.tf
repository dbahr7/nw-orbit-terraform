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

variable "hostname" {
  type        = string
  description = "Public hostname served by this instance (e.g. canary.myorbit.example.com). Used for the ACM cert domain name and the ALB listener-rule host_header condition. DNS validation records must be added manually to the corresponding zone after apply."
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

variable "listener_rule_priority" {
  type        = number
  default     = 100
  description = "ALB listener rule priority. Must be unique across all rules on the web ALB's 443 listener in this environment."
}

variable "public_key" {
  type        = string
  description = "RSA public key used to create the EC2 keypair for this instance. Retrieve the password via `aws ec2 get-password-data --instance-id <id> --priv-launch-key <private-key-file>`. Use the same private key for microservices ec2 from 1Password."
}
