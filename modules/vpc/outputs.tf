output "private_data_route_table_id" {
  description = "ID of the route table for the private data subnets (default route via the NAT gateway)."
  value       = aws_route_table.private-data.id
}

output "nat_gateway_id" {
  description = "ID of the VPC's NAT gateway."
  value       = aws_nat_gateway.nat.id
}
