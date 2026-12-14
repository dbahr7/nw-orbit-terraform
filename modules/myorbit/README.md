# myorbit module

Terraform module to provision the myorbit Windows Server EC2 instance and expose it through the
existing `web` ALB of the environment.

## What it creates

- `aws_instance.myorbit` in a private subnet of the named VPC, with an IAM instance profile
  (SSM Parameter Store read under `parameter_store_prefix` and `/COMMON/`, KMS decrypt via SSM,
  S3 access to `bucket_name` and `docvault_bucket_name`, `AmazonSSMManagedInstanceCore`)
- `aws_key_pair.myorbit` from `public_key`
- A security group allowing HTTP from the ALB, plus ingress rules on the existing RDS and Valkey
  security groups so the instance can reach them
- Per entry in `target_groups`: a target group, attachment, and HTTPS listener rule on the
  `web` ALB (host-header match on `hostname` plus `additional_listener_hostnames`), and
  optionally an ACM certificate attached to the listener (`attach_certificate`)

## Prerequisites

The VPC, the `web` ALB with its 443 listener, and the ALB/RDS/Valkey security groups must already
exist; the module looks them up with data sources.

## Usage

```hcl
module "myorbit" {
  source = "../../modules/myorbit"

  application            = local.application
  environment            = local.environment
  vpc_name               = "${local.application}-${local.environment}-main"
  parameter_store_prefix = local.parameter_store_prefix
  bucket_name            = local.bucket_name
  docvault_bucket_name   = local.docvault_bucket_name
  ami                    = "ami-xxxxxxxxxxxxxxxxx"
  public_key             = "ssh-rsa AAAA..."

  target_groups = {
    myorbit = {
      hostname = "myorbit.example.com"
      attach_certificate = {
        domain_name = "myorbit.example.com"
      }
      priority = 100 # unique across all rules on the web ALB's 443 listener
    }
  }
}
```

## After apply

- Add the records from the `cert_validation_records` output to the matching Cloudflare zone.
- Point the hostnames at the `cname_target` output (proxied; the ALB only accepts Cloudflare ranges).
- Connect with `aws ssm start-session --target <instance_id>`. Retrieve the Windows password with
  `aws ec2 get-password-data --instance-id <id> --priv-launch-key <private-key-file>`.

## Inputs and outputs

See `variables.tf` and `outputs.tf`; every input and output is typed and described there.
