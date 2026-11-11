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
    admin_user = var.lab.default_admin_user
    networks   = local.networks
    dns        = var.lab.dns
    firewall   = var.lab.firewall
    vpn        = local.vpn
    vms = {
      for key, vm in local.vms : key => {
        group          = vm.group
        name           = vm.name
        kind           = vm.kind
        os             = vm.os
        role           = vm.role
        admin_user     = vm.admin_user
        admin_password = vm.admin_password
        nics           = vm.nics
      }
    }
  }
}
