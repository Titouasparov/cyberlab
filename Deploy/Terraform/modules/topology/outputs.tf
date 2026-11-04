output "networks" {
  description = "One entry per group x subnet, transit included. Key: <group>/<subnet>"
  value       = local.networks
}

output "vms" {
  description = "Border, routers and machines. Key: border, <group>/router or <group>/<machine>"
  value       = local.vms
}

output "facts" {
  description = "What the Ansible side needs (cyberlab inventory)"
  value = {
    networks = local.networks
    dns      = var.lab.dns
    vms = {
      for key, vm in local.vms : key => {
        group = vm.group
        name  = vm.name
        kind  = vm.kind
        os    = vm.os
        role  = vm.role
        nics  = vm.nics
      }
    }
  }
}
