output "cluster_id" {
  description = "ID (ARN) of the nw-orbit ECS cluster."
  value       = module.nw_orbit_cluster.cluster_id
}
