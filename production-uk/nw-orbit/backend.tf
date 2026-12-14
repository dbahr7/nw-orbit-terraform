terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    region  = "eu-west-1"
    bucket  = "nw-orbit-production-uk-nw-orbit-222222222222"
    key     = "terraform.tfstate"
    profile = ""
    encrypt = "true"

    dynamodb_table = "nw-orbit-production-uk-nw-orbit-222222222222-lock"
  }
}
