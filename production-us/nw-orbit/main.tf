module "s3_bucket" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.bucket_name
}

module "s3_bucket_docvault" {
  source      = "../../modules/s3_bucket"
  bucket_name = local.docvault_bucket_name
}

module "cloudtrail" {
  source      = "../../modules/cloudtrail"
  application = local.application
  environment = local.environment

  retention = {
    cloudwatch_retention_days = 90
    s3_glacier_ir_after_days  = 90
    s3_expire_after_days      = 400
  }

  data_event_bucket_arns = [module.s3_bucket_docvault.bucket_arn]
}

module "valkey" {
  source = "../../modules/valkey"

  environment                = local.environment
  vpc_name                   = "${local.application}-${local.environment}-main"
  parameter_store_prefix     = local.parameter_store_prefix
  description                = "valkey for ${local.application}"
  replication_group_id       = "${local.application}-${local.environment}"
  node_type                  = "cache.t4g.medium"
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
  instance_class         = "db.m7i.8xlarge" # starting production size
  storage                = 2750
  max_allocated_storage  = 0

  # gp3 defaults to its 3000 IOPS / 125 MiB/s floor, which a 2750 GB SQL Server
  # will saturate under load and mask the real bottleneck. 12000/500 is a first
  # pass -- a second round of stress tests will tell us whether it needs raising
  # (this class supports up to 80000 IOPS / 2000 MiB/s).
  iops               = 12000
  storage_throughput = 500

  # Multi-AZ was deliberately turned OFF by hand to speed up the restore and
  # rename cycles the team keeps running against this instance. This is NOT
  # drift -- do not "fix" it. Revisit before go-live: production is expected to
  # be Multi-AZ, and single-AZ understates write latency because it skips
  # synchronous replication.
  multi_az = false

  # 5s (not the usual 60s) for the stress test window. Enhanced Monitoring is
  # OS-level, so this is what surfaces disk queue depth and per-device IO
  # saturation -- detail Performance Insights and DBM cannot show.
  monitoring_interval = 5

  # Without this, the instance_class change would sit in PendingModifiedValues
  # until the Sat:08:00 maintenance window, while the ECS and EC2 changes land
  # immediately -- i.e. 16 tasks hammering a db.t3.xlarge. Applying now instead.
  # NOTE: the class change restarts the instance, and because Multi-AZ is off
  # that is a real outage, not a failover. Expect several minutes down.
  apply_immediately = true

  bucket_name = local.bucket_name
  tde_enabled = true

  enabled_cloudwatch_logs_exports = ["error", "agent"]
  datadog_log_forwarder_lambda    = "DatadogIntegration-ForwarderStack-EXAMPL-Forwarder-EXAMPLE0001"
}

data "aws_acm_certificate" "cert" {
  domain   = "*.${local.domain}"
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

  rds_sg_id            = module.database.sg_id
  docvault_enabled     = true
  docvault_bucket_name = module.s3_bucket_docvault.bucket_name
  valkey_enabled       = true
  valkey_sg_id         = module.valkey.sg_id

  allowed_origins = "https://app.orbitplatform.example.com,https://orbitplatform.example.com,https://www.orbitplatform.example.com,https://canary.orbitplatform.example.com,https://orbitos.example.com,https://www.orbitos.example.com"


  # TEMPORARY (target removal ~2026-09-19): point socket.io traffic at
  # the temporary testingcanary.orbitplatform.example.com hostname. See also the temp
  # listener rule in testingcanary_route.tf that routes that hostname to the
  # session target group. Remove this line and delete testingcanary_route.tf
  # together after cutover.
  socket_io_address = "https://testingcanary.orbitplatform.example.com"

  # Real production sizing -- these replace the earlier small placeholders and
  # are expected to be at or near the final values, pending stress test results.
  web_count     = 8
  session_count = 8

  microservices_ec2_enabled = true

  # Real production sizing, two sizes up from the module default t3.large
  # (2 vCPU/8 GiB) -- likely close to final, pending stress test results.
  microservices_instance_type = "t3.2xlarge"

  ami = "ami-0952adfd00eb27814" # Windows Server 2022, us-west-2

  site_name   = "US Orbit Platform"
  server_name = "US.Prod.OrbitPlatform"

  dd_account_name              = local.dd_account_name
  datadog_log_forwarder_lambda = "DatadogIntegration-ForwarderStack-EXAMPL-Forwarder-EXAMPLE0001"
  database_monitoring_enabled  = true

  container_insights_enabled = true

  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCtlw7uHkJBaRRwx45R66R05wmSb8+D69rHTtXfcBPG63MNzIMo6yeK+QowUpeD7k0VsFGssmRBNhxXC7m2zcylft/cWHg+MmZ608iETauAK1eBZ9yrFsB9LTMT+j+0yyrCTYbDN/pYR88YQ5AVTSBwq3XZ4IxLi3C20mUi+ZxnYrVmKfKbqruAks1wtXq9pWDCnzg2JYslhNXitb21dE0ahQeDjQuWwHsRVvIF4f8H0Cd5aUKo9ecaqXlUFx+qBwhMnNek77sXzURqC1OA5MY1tfoaDcw1VhivKlpZgIYJFX+xO1ogLsIVGTVojzTE5+IkIsf4ijDjWgTdKwbANJM3BrvjFGHVWowRBrd2t3bNJKyeqjtGFLDchj7uNg/9upYRV4lisrcmROEf7VYErhMa+a+bOK5YN+9yW6VKPJviPaymxX2jW/wr4/uAOqCY8WNah8lMrTG6dz0nB/cDOfbu0gkJi9hRhWqEislGXJh3yBjYoaORY9JaEDzdfaxctZx3KHtqba6zxPiwe4bm5lr6xTnVm2FmeJ9tmJ11eSVbPCGAib2T/ofspt81Zxfa17etl8GIzdflEjTLovRiKOlPjaZmvgeVMjSz+B2HJwUt8Zog+NRObxX1LiIB0TMBMQ0l4bQBYSjA7HNsEQ97/QaVgnrf/UT8l5T+44jZQn9gpw==" #nw-orbit-production-us ec2 - private key is in 1Pass
}

module "myorbit" {
  source = "../../modules/myorbit"

  application            = local.application
  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  bucket_name            = local.bucket_name
  docvault_bucket_name   = local.docvault_bucket_name
  hostname               = "canary.myorbit.example.com"
  ami                    = "ami-05eea18612b5be529"

  # Reuses the nw_orbit_ecs public key above — one 1Password entry per env unlocks both instances.
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCtlw7uHkJBaRRwx45R66R05wmSb8+D69rHTtXfcBPG63MNzIMo6yeK+QowUpeD7k0VsFGssmRBNhxXC7m2zcylft/cWHg+MmZ608iETauAK1eBZ9yrFsB9LTMT+j+0yyrCTYbDN/pYR88YQ5AVTSBwq3XZ4IxLi3C20mUi+ZxnYrVmKfKbqruAks1wtXq9pWDCnzg2JYslhNXitb21dE0ahQeDjQuWwHsRVvIF4f8H0Cd5aUKo9ecaqXlUFx+qBwhMnNek77sXzURqC1OA5MY1tfoaDcw1VhivKlpZgIYJFX+xO1ogLsIVGTVojzTE5+IkIsf4ijDjWgTdKwbANJM3BrvjFGHVWowRBrd2t3bNJKyeqjtGFLDchj7uNg/9upYRV4lisrcmROEf7VYErhMa+a+bOK5YN+9yW6VKPJviPaymxX2jW/wr4/uAOqCY8WNah8lMrTG6dz0nB/cDOfbu0gkJi9hRhWqEislGXJh3yBjYoaORY9JaEDzdfaxctZx3KHtqba6zxPiwe4bm5lr6xTnVm2FmeJ9tmJ11eSVbPCGAib2T/ofspt81Zxfa17etl8GIzdflEjTLovRiKOlPjaZmvgeVMjSz+B2HJwUt8Zog+NRObxX1LiIB0TMBMQ0l4bQBYSjA7HNsEQ97/QaVgnrf/UT8l5T+44jZQn9gpw==" # nw-orbit-production-us — private key in 1Password
}
