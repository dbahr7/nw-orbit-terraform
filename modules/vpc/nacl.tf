# Network ACLs for Orbit.
#
# Rule numbering convention (per NACL):
#   100-120  fixed rules (internet-facing, NAT, etc.)
#   130+     per-AZ rules (one rule per subnet CIDR, spaced by 10)
#

locals {
  public_cidrs  = values(module.vpc_cidrs.cidrs[var.environment]["subnets"]["public"])
  compute_cidrs = values(module.vpc_cidrs.cidrs[var.environment]["subnets"]["private-compute"])
  data_cidrs    = values(module.vpc_cidrs.cidrs[var.environment]["subnets"]["private-data"])

  # ── PUBLIC NACL RULES ──────────────────────────────────────────────────────

  public_ingress_rules = { for r in concat(
    [
      # Allow inbound HTTP and HTTPS from the internet
      { key = "http", rule_no = 100, from_port = 80, to_port = 80, cidr = "0.0.0.0/0" },
      { key = "https", rule_no = 110, from_port = 443, to_port = 443, cidr = "0.0.0.0/0" },
      # Return traffic from internet to NAT gateway (Datadog, external APIs, etc.)
      { key = "return-inet", rule_no = 120, from_port = 1024, to_port = 65535, cidr = "0.0.0.0/0" },
    ],
    # Traffic from ECS tasks back to the ALB (one per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "return-compute-${i}"
      rule_no   = 130 + i * 10
      from_port = 1024
      to_port   = 65535
      cidr      = cidr
    }],
    # SMTP submission from compute tier transiting through public subnet to NAT gateway (one per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "smtp-587-${i}"
      rule_no   = 160 + i * 10
      from_port = 587
      to_port   = 587
      cidr      = cidr
    }]
  ) : r.key => r }

  public_egress_rules = { for r in concat(
    [
      # Return traffic to internet (responses back to Cloudflare/clients)
      { key = "return-inet", rule_no = 100, from_port = 1024, to_port = 65535, cidr = "0.0.0.0/0" },
      # Outbound HTTPS via NAT gateway (forwards compute tier traffic to internet)
      { key = "nat-443", rule_no = 110, from_port = 443, to_port = 443, cidr = "0.0.0.0/0" },
      # Outbound SMTP submission via NAT gateway (SendGrid email)
      { key = "nat-587", rule_no = 120, from_port = 587, to_port = 587, cidr = "0.0.0.0/0" },
    ],
    # ALB to ECS web service on port 80 (one rule per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "to-compute-80-${i}"
      rule_no   = 130 + i * 10
      from_port = 80
      to_port   = 80
      cidr      = cidr
    }],
    # ALB to ECS session service on port 3000 (one rule per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "to-compute-3000-${i}"
      rule_no   = 160 + i * 10
      from_port = 3000
      to_port   = 3000
      cidr      = cidr
    }],
  ) : r.key => r }

  # ── COMPUTE NACL RULES ─────────────────────────────────────────────────────

  compute_ingress_rules = { for r in concat(
    [
      # Return traffic from internet via NAT (Datadog, external APIs, etc.)
      { key = "return-inet", rule_no = 100, from_port = 1024, to_port = 65535, cidr = "0.0.0.0/0" },
    ],
    # From ALB on port 80 (one rule per public AZ)
    [for i, cidr in local.public_cidrs : {
      key       = "from-public-80-${i}"
      rule_no   = 130 + i * 10
      from_port = 80
      to_port   = 80
      cidr      = cidr
    }],
    # From ALB on port 3000 (one rule per public AZ)
    [for i, cidr in local.public_cidrs : {
      key       = "from-public-3000-${i}"
      rule_no   = 160 + i * 10
      from_port = 3000
      to_port   = 3000
      cidr      = cidr
    }],
    # Return traffic from RDS and Valkey (one rule per data AZ)
    [for i, cidr in local.data_cidrs : {
      key       = "return-data-${i}"
      rule_no   = 190 + i * 10
      from_port = 1024
      to_port   = 65535
      cidr      = cidr
    }]
  ) : r.key => r }

  compute_egress_rules = { for r in concat(
    [
      # Outbound HTTPS to internet via NAT gateway (Datadog, external APIs, package registries)
      { key = "nat-443", rule_no = 100, from_port = 443, to_port = 443, cidr = "0.0.0.0/0" },
      # Outbound SMTP submission to internet via NAT gateway (SendGrid email)
      { key = "nat-587", rule_no = 120, from_port = 587, to_port = 587, cidr = "0.0.0.0/0" },
    ],
    # To RDS SQL Server (one rule per data AZ)
    [for i, cidr in local.data_cidrs : {
      key       = "to-rds-${i}"
      rule_no   = 130 + i * 10
      from_port = 1433
      to_port   = 1433
      cidr      = cidr
    }],
    # To Valkey/Redis (one rule per data AZ)
    [for i, cidr in local.data_cidrs : {
      key       = "to-valkey-${i}"
      rule_no   = 160 + i * 10
      from_port = 6379
      to_port   = 6379
      cidr      = cidr
    }],
    # Return traffic to ALB (one rule per public AZ)
    [for i, cidr in local.public_cidrs : {
      key       = "return-public-${i}"
      rule_no   = 190 + i * 10
      from_port = 1024
      to_port   = 65535
      cidr      = cidr
    }]
  ) : r.key => r }

  # ── DATA NACL RULES ────────────────────────────────────────────────────────

  data_ingress_rules = { for r in concat(
    # From ECS/EC2 to RDS SQL Server (one rule per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "from-compute-rds-${i}"
      rule_no   = 130 + i * 10
      from_port = 1433
      to_port   = 1433
      cidr      = cidr
    }],
    # From ECS/EC2 to Valkey (one rule per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "from-compute-valkey-${i}"
      rule_no   = 160 + i * 10
      from_port = 6379
      to_port   = 6379
      cidr      = cidr
    }]
  ) : r.key => r }

  data_egress_rules = { for r in concat(
    # Return traffic to compute tier only (one rule per compute AZ)
    [for i, cidr in local.compute_cidrs : {
      key       = "return-compute-${i}"
      rule_no   = 130 + i * 10
      from_port = 1024
      to_port   = 65535
      cidr      = cidr
    }]
  ) : r.key => r }
}

# ── PUBLIC NACL ──────────────────────────────────────────────────────────────

resource "aws_network_acl" "public" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [for s in aws_subnet.public : s.id]
  tags       = { Name = "${var.application}-${var.environment}-public-nacl" }
}

resource "aws_network_acl_rule" "public_ingress" {
  for_each       = local.public_ingress_rules
  network_acl_id = aws_network_acl.public.id
  egress         = false
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}

resource "aws_network_acl_rule" "public_egress" {
  for_each       = local.public_egress_rules
  network_acl_id = aws_network_acl.public.id
  egress         = true
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}

# ── COMPUTE NACL ─────────────────────────────────────────────────────────────

resource "aws_network_acl" "compute" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [for s in aws_subnet.private-compute : s.id]
  tags       = { Name = "${var.application}-${var.environment}-compute-nacl" }
}

resource "aws_network_acl_rule" "compute_ingress" {
  for_each       = local.compute_ingress_rules
  network_acl_id = aws_network_acl.compute.id
  egress         = false
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}

resource "aws_network_acl_rule" "compute_egress" {
  for_each       = local.compute_egress_rules
  network_acl_id = aws_network_acl.compute.id
  egress         = true
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}

# ── DATA NACL ─────────────────────────────────────────────────────────────────

resource "aws_network_acl" "data" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [for s in aws_subnet.private-data : s.id]
  tags       = { Name = "${var.application}-${var.environment}-data-nacl" }
}

resource "aws_network_acl_rule" "data_ingress" {
  for_each       = local.data_ingress_rules
  network_acl_id = aws_network_acl.data.id
  egress         = false
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}

resource "aws_network_acl_rule" "data_egress" {
  for_each       = local.data_egress_rules
  network_acl_id = aws_network_acl.data.id
  egress         = true
  rule_number    = each.value.rule_no
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = each.value.cidr
  from_port      = each.value.from_port
  to_port        = each.value.to_port
}
