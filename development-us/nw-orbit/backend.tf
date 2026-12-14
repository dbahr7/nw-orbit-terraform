terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    region  = "us-west-2"
    bucket  = "nw-orbit-development-us-nw-orbit-111111111111"
    key     = "terraform.tfstate"
    profile = ""
    encrypt = "true"

    dynamodb_table = "nw-orbit-development-us-nw-orbit-111111111111-lock"
  }
}
