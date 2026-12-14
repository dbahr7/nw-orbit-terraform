module "vpc" {
  source      = "../../modules/vpc"
  application = local.application
  environment = local.environment
  region      = local.region

  flow_logs_enabled = true
  flow_logs_retention = {
    cloudwatch_retention_days = 30
    s3_glacier_ir_after_days  = 90
    s3_expire_after_days      = 400
  }
}
