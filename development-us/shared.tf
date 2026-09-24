terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

locals {
  region                 = "us-west-2"
  environment            = "development-us"
  application            = "nw-orbit"
  parameter_store_prefix = "/${local.environment}/${local.application}/"
  bucket_name            = "${local.application}-${local.environment}"
  docvault_bucket_name   = "${local.bucket_name}-docvault"
  domain                 = "orbit-dev.nwdev.example.com"
  dd_account_name        = "impact_platform_development"
}

provider "aws" {
  region = local.region

  default_tags {
    tags = {
      environment = local.environment
      application = local.application
      namespace   = local.application
      managed-by  = "Terraform"
      Department  = "Digital Platforms"
    }
  }
}