module "s3_bucket" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.bucket_name
}

module "s3_bucket_docvault" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.docvault_bucket_name
}

# Enable after validating in development-us. Uncomment to activate.
# module "cloudtrail" {
#   source      = "../../modules/cloudtrail"
#   application = local.application
#   environment = local.environment
#
#   retention = {
#     cloudwatch_retention_days = 90
#     s3_glacier_ir_after_days  = 90
#     s3_expire_after_days      = 400
#   }
#
#   data_event_bucket_arns = [module.s3_bucket_docvault.bucket_arn]
# }

module "valkey" {
  source = "../../modules/valkey"

  environment                = local.environment
  vpc_name                   = "${local.application}-${local.environment}-main"
  parameter_store_prefix     = local.parameter_store_prefix
  description                = "valkey for ${local.application}"
  replication_group_id       = "${local.application}-${local.environment}"
  num_cache_clusters         = 2
  automatic_failover_enabled = true
  multi_az_enabled           = true
}

module "database" {
  source                 = "../../modules/rds"
  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  instance_name          = "${local.application}-${local.environment}"
  db_username            = replace(local.application, "-", "_")
  instance_class         = "db.r8i.xlarge"
  storage                = 100
  monitoring_interval    = 60
  bucket_name            = local.bucket_name
}

data "aws_acm_certificate" "cert" {
  domain   = local.domain
  statuses = ["ISSUED"]
}

module "nw_orbit_ecs" {
  source                 = "../../modules/nw_orbit_ecs"
  environment            = local.environment
  application            = local.application
  region                 = local.region
  parameter_store_prefix = local.parameter_store_prefix
  bucket_name            = local.bucket_name
  vpc_name               = "${local.application}-${local.environment}-main"
  domain                 = local.domain
  certificate_arn        = data.aws_acm_certificate.cert.arn

  valkey_enabled = true
  valkey_sg_id   = module.valkey.sg_id
  rds_sg_id      = module.database.sg_id

  docvault_enabled     = true
  docvault_bucket_name = module.s3_bucket_docvault.bucket_name

  allowed_origins = "https://app.orbitplatform-eu.example.com,https://orbitplatform-eu.example.com"

  web_count     = 2
  session_count = 2

  microservices_ec2_enabled = true

  # Microservices AMI, eu-west-1 (AMI IDs are region-specific). Formerly the module default;
  # kept identical so the running instance is not replaced.
  ami = "ami-0440a5f5e96917e8f"

  site_name   = "EU Orbit Platform"
  server_name = "EU.Prod.OrbitPlatform"

  dd_account_name              = local.dd_account_name
  datadog_log_forwarder_lambda = "datadog-forwarder-Forwarder-EXAMPLE0001"
  database_monitoring_enabled  = true

  # Public half of the nw-orbit-production-uk EC2 key pair; the private key is kept outside Terraform.
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDXNKmA2abb/+ek2xyhj7wxy2FHHCuaAorldlXihWpukS0GNGsNhcWoOyqUbwpIAtBPolhw5o56w5L/0RwvqVdJzYqgLhjaS0yY75/4iU7Ui5amgDc2rrecbwp2cx8myFnE4w6B+P6O7asHo1ekqN4HtRxHHxhVR1N8qQ44KNW/HiFZy4NXC2RdQc7hjI70IElKwXnwo2LWRAG/q8cIrzR1xYZ6J5MoRGpybPqG0wvPtu9ZS4dGj0vCRaMvC1crH+3AOt6Ra9/8iqA38AEijSi9lTQGAaQxe35BmsB4DGQydIXzKaRcSOILEQ9goAp5BXkWUA+TkkvzV1HswM1tgvR5fOTrq/CJ8wfkufh5fV598qCZ2ZFq7MB1g9U+VQEjSh0i+j28AfF8Z2zvvZDiLwJcLUpRwAi4/qqkwFYirdH3Axmy5mDgzjgg5QFPsgQHJ5jD4CaoTfPVEPBUqubrTh6rgrp9I0Ns3UOBPurYv7/oHGYBUXMoB08RcqurgqvmvQM="
}

module "database_bridge" {
  source = "../../modules/database_bridge"

  environment            = local.environment
  application            = local.application
  region                 = local.region
  parameter_store_prefix = "${local.parameter_store_prefix}database_bridge/"
  vpc_name               = "${local.application}-${local.environment}-main"
  cluster_id             = module.nw_orbit_ecs.cluster_id

  rds_sg_id     = module.database.sg_id
  database_host = module.database.host

  dd_account_name              = local.dd_account_name
  datadog_log_forwarder_lambda = "datadog-forwarder-Forwarder-EXAMPLE0001"

  # This key pair may be shared across any other external services that need bridged access to the database
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCxqINk0n+tnz2+JpUUDqVW8nKWVB44+4SAQaKIJbZxgMAqj6SxXb7pWpfT4Ae2SaY60dJSPEzShKdtPfAZWtidrQnptmu2q3qVC25I94fYMrcB1/df5STFt67/vCNIyBJyUI+hZt0fQwZxFgAiltGEm9u7DtVLBr0h4PwYI4UD9X28X1tLUfJoYRxM5lYZYD+w94hS45tp5boXTJXuOOiAHfCh6cFIrDs5fzyO7nzLU/XtzBnQ5mJK5Oq8Smiqc0ldh2Zb9ojdMOXqhh5Shi5ddJPUvBfvdxcKtKoKlIQJMXXvn6xEUKPVc0PDPcXj8ybOY5G1GQLh6A0K4+fpMMo/ metabase-bridge"
}
