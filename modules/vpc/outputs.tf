output "private_data_route_table_id" {
  value = aws_route_table.private-data.id
}

output "nat_gateway_id" {
  value = aws_nat_gateway.nat.id
}
