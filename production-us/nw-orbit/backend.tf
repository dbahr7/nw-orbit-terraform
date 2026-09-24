terraform {
  required_version = ">= 1.0.0"

  backend "s3" {
    region  = "us-west-2"
    bucket  = "nw-orbit-production-us-nw-orbit-222222222222"
    key     = "terraform.tfstate"
    profile = ""
    encrypt = "true"

    dynamodb_table = "nw-orbit-production-us-nw-orbit-222222222222-lock"
  }
}
