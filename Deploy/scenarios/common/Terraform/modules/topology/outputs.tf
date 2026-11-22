output "networks" {
  description = "One entry per group x subnet, plus a transit per group with lab.subrouter. Key: <group>/<subnet>"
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
    # Border: what it NATs to the WAN (the plugin used to hardcode it)
    firewall = { nat_sources = [local.addressing.lab_range] }
    border = {
      wan_subnet = cidrsubnet(var.lab.border.wan_address, 0, 0)
      # the address it carries on each VLAN it routes. Key: <group>/<subnet>
      trunk = local.border_addresses
    }
    # Router of each group: who reaches which subnet
    router = {
      students_can_reach = var.lab.router.students_can_reach
      allowed_flows      = var.lab.router.allowed_flows
    }
    vpn = local.vpn
    vms = {
      for key, vm in local.vms : key => {
        group          = vm.group
        name           = vm.name
        hostname       = vm.hostname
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
