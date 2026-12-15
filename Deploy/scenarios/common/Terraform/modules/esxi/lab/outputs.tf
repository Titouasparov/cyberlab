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

output "vmx" {
  description = "Per VM name: template and vmx lines, input of Terraform/scripts/gen_vmx.py"
  sensitive   = true
  value       = { for vm in module.vm : vm.vmx.name => vm.vmx }
}
