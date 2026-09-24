module "vpc" {
  source      = "../../modules/vpc"
  application = local.application
  environment = local.environment
  region      = local.region
}

moved {
  from = aws_route.private_data_nat
  to   = module.vpc.aws_route.private_data_nat
}

