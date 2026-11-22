output "facts" {
  description = "Input of cyberlab inventory"
  value       = module.topology.facts
}

output "networks" {
  description = "One entry per group x subnet. Key: <group>/<subnet>"
  value       = module.topology.networks
}

output "vms" {
  description = "Border, routers and machines. Key: border, <group>/router or <group>/<machine>"
  value       = module.topology.vms
}
