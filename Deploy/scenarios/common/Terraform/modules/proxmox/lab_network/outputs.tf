output "networks" {
  description = "One entry per group x subnet. Key: <group>/<subnet>"
  value       = module.topology.networks
}
