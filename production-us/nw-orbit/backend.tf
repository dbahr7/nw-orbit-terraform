terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    region  = "us-west-2"
    bucket  = "nw-orbit-production-us-nw-orbit-396421249317"
    key     = "terraform.tfstate"
    profile = ""
    encrypt = "true"

    dynamodb_table = "nw-orbit-production-us-nw-orbit-396421249317-lock"
  }
}
