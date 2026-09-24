# AWS Workspace access — DEV environment only (Zach's dev environment, temporary)
# Allows direct SQL Server access from the AWS Workspace network via VPC peering

resource "aws_route" "workspace_peering" {
  route_table_id            = module.vpc.private_data_route_table_id
  destination_cidr_block    = "172.30.1.0/24"
  vpc_peering_connection_id = "pcx-03e240113308e0e5b"
}

resource "aws_network_acl_rule" "workspace_sql_ingress" {
  network_acl_id = "acl-07f7dac6c31472c42"
  egress         = false
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "172.30.0.0/16"
  from_port      = 1433
  to_port        = 1433
}

resource "aws_network_acl_rule" "workspace_sql_egress" {
  network_acl_id = "acl-07f7dac6c31472c42"
  egress         = true
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "172.30.0.0/16"
  from_port      = 1024
  to_port        = 65535
}
