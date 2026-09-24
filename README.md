# nw-orbit-terraform

A **sanitized reference copy** of a production multi-account, multi-region AWS
estate managed with Terraform. Names, domains, and account IDs have been
replaced; the architecture is unchanged.

This is a personal reference/portfolio artifact. It is not runnable as-is: the
S3 backends, AMIs, ACM certificates, and SSM parameters it points at do not
exist.

## What this estate contains

Three environments (`development-us`, `production-us`, `production-uk`), each
split into a `vpc` layer and an application layer, with shared modules under
`modules/`:

| Module | What it does |
|---|---|
| `vpc` / `vpc_cidrs` | VPC, subnets, route tables, and the Network ACL design |
| `nw_orbit_ecs` | ECS Fargate services (web, session), ALB, SSM parameter tree |
| `ecs_cluster` | Shared ECS cluster + capacity |
| `microservices_ec2` | Windows EC2 running scheduled/cron services |
| `myorbit` | Legacy Windows EC2 app kept alive for support functions |
| `rds` | SQL Server RDS with Database Monitoring |
| `mssql_datadog` | Sidecar container running the Datadog SQL Server check |
| `datadog_container_definition` | Reusable Datadog agent sidecar definition |
| `datadog_log_forwarder_lambda` | CloudWatch -> Datadog log shipping |
| `database_bridge` | SSH bastion/proxy for third-party BI access |
| `s3_bucket` | Bucket factory with access logging |
| `valkey` | ElastiCache (Valkey) cluster |
| `cloudtrail` | Org-level CloudTrail |
| `tfstate_backend` | Bootstrap for the S3 + DynamoDB state backend |

Patterns worth reading for: per-environment state backends, cross-account log
delivery, sidecar-based observability, secrets kept out of code entirely, and a
NACL design that works within the 20-rule-per-ACL limit.

## How it was anonymized

Sourced from git-tracked files only, at a single commit — no upstream history,
no `.terraform/` caches, no state files.

**Replaced:** product and organization names; all first-party domains (now
`*.example.com`, per RFC 2606); the two company AWS account IDs (now
`111111111111` / `222222222222`); nine real third-party allowlisted public IPs
(now `203.0.113.0/24`, per RFC 5737); an internal issue-tracker URL.

**Deliberately kept,** because removing them would break the meaning of the
code: RFC1918 CIDRs (private and non-identifying — the addressing plan *is* the
point of the VPC/NACL modules); third-party SaaS vendor names (Datadog,
Cloudflare, Sentry, SendGrid, Transifex, Metabase, Domo); and AWS's own
published ELB log-delivery account IDs in `modules/s3_bucket`.

**Nothing was redacted from the secrets themselves** — there was nothing to
redact. Every sensitive SSM parameter is committed as `value = "PLACEHOLDER"`
with `lifecycle { ignore_changes = [value] }`, and real values are populated
out of band.
