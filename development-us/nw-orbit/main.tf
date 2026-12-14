module "s3_bucket" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.bucket_name
}

module "s3_bucket_docvault" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.docvault_bucket_name
}

module "valkey" {
  source = "../../modules/valkey"

  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  description            = "valkey for ${local.application}"
  replication_group_id   = "${local.application}-${local.environment}"
}

module "database" {
  source                 = "../../modules/rds"
  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  instance_name          = "${local.application}-${local.environment}"
  db_username            = replace(local.application, "-", "_")
  ca_cert_identifier     = "rds-ca-rsa2048-g1"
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

  allowed_origins = "https://app-orbit-dev.nwdev.example.com,https://orbit-dev.nwdev.example.com,http://localhost,https://localhost"

  web_count = 2

  dd_account_name              = local.dd_account_name
  datadog_log_forwarder_lambda = "datadog-forwarder-Forwarder-EXAMPLE0001"
  database_monitoring_enabled  = true

  site_name   = "DEV Orbit Platform"
  server_name = "US.Dev.OrbitPlatform"

  microservices_ec2_enabled = true

  ami = "ami-0fb8e4006e2af065e" # Windows Server 2022 for us-west-2

  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCs55UEx6H+NBf0vhaQoEp/He7tKMGWPLSCYTKHo9wfs+WWuADAK6/YVv83c0qtXDYC8Yejt3DS70IIV1RtJEV0kTGrouGmCiEyeMzl7OJ9HG/fLXk2i6YWnCcUVrDaz384Djmq/vV/BgeSuvIxfL6lditTjjNIJhAhUDJFu6GCLzX1Kglwrsb0OXt/C8jbGjE7Tog0RxoOJFK01RlL3Z02d6H/uay0vbIsZoppzD8u1rEw4LreRGTebgvpS2FtoMgvP9YqgDLdfO6md++2PCmjWd0TIujXengvj5EGx6M0EiRAkeDoxtA5/5WGuFaHKukmngpDc2HAGDqQHHlf536beW5/aiPdkO6kh/S/yipzps/jWzNNjEINq4K2mfqcUi6/Ef3IttE4VhV3pGBx87BHZzEToKgozMwtMCdTjgKOE0MnAtfU+AysdyG4sJpmkxLChLEshCNUOuOC0iF+nbWFAvY986svW691HOa4ixD1aczZVZHH0U3eb4s1EUXyTf3iWXhZZwGbLXyaOK/7aAA/bDVqNh8mLMLUoU46++NPlhzGHkF8I0e48QMXlK2Ct6B57Rzejou/yXAyVcxU01EcJJWpr7Qd/+fOpO6RfCu0ExqtczDou/ECiPRKVmGa9qbAbCw2C3s63XKjrqG2CihQexIjB2/NeMbn8ME+WOgLFw==" # DEV ec2 - private key is in 1Pass

}

module "myorbit" {
  source = "../../modules/myorbit"

  application            = local.application
  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  bucket_name            = local.bucket_name
  docvault_bucket_name   = local.docvault_bucket_name
  ami                    = "ami-05eea18612b5be529" # Windows Server AMI for myorbit, us-west-2 (AMI IDs are region-specific)
  instance_type          = "t3.medium"

  target_groups = {
    myorbit = {
      hostname = "myorbit.nwdev.example.com"
      attach_certificate = {
        domain_name = "myorbit.nwdev.example.com"
      }
      priority = 650
    }
  }

  # Reuses the nw_orbit_ecs public key above — one 1Password entry per env unlocks both instances.
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCs55UEx6H+NBf0vhaQoEp/He7tKMGWPLSCYTKHo9wfs+WWuADAK6/YVv83c0qtXDYC8Yejt3DS70IIV1RtJEV0kTGrouGmCiEyeMzl7OJ9HG/fLXk2i6YWnCcUVrDaz384Djmq/vV/BgeSuvIxfL6lditTjjNIJhAhUDJFu6GCLzX1Kglwrsb0OXt/C8jbGjE7Tog0RxoOJFK01RlL3Z02d6H/uay0vbIsZoppzD8u1rEw4LreRGTebgvpS2FtoMgvP9YqgDLdfO6md++2PCmjWd0TIujXengvj5EGx6M0EiRAkeDoxtA5/5WGuFaHKukmngpDc2HAGDqQHHlf536beW5/aiPdkO6kh/S/yipzps/jWzNNjEINq4K2mfqcUi6/Ef3IttE4VhV3pGBx87BHZzEToKgozMwtMCdTjgKOE0MnAtfU+AysdyG4sJpmkxLChLEshCNUOuOC0iF+nbWFAvY986svW691HOa4ixD1aczZVZHH0U3eb4s1EUXyTf3iWXhZZwGbLXyaOK/7aAA/bDVqNh8mLMLUoU46++NPlhzGHkF8I0e48QMXlK2Ct6B57Rzejou/yXAyVcxU01EcJJWpr7Qd/+fOpO6RfCu0ExqtczDou/ECiPRKVmGa9qbAbCw2C3s63XKjrqG2CihQexIjB2/NeMbn8ME+WOgLFw==" # nw-orbit-development-us — private key in 1Password
}

moved {
  from = module.myorbit.aws_acm_certificate.myorbit
  to   = module.myorbit.aws_acm_certificate.main["myorbit"]
}

moved {
  from = module.myorbit.aws_lb_listener_certificate.myorbit
  to   = module.myorbit.aws_lb_listener_certificate.main["myorbit"]
}

moved {
  from = module.myorbit.aws_lb_listener_rule.myorbit
  to   = module.myorbit.aws_lb_listener_rule.main["myorbit"]
}

moved {
  from = module.myorbit.aws_lb_target_group.myorbit
  to   = module.myorbit.aws_lb_target_group.main["myorbit"]
}

moved {
  from = module.myorbit.aws_lb_target_group_attachment.myorbit
  to   = module.myorbit.aws_lb_target_group_attachment.main["myorbit"]
}
