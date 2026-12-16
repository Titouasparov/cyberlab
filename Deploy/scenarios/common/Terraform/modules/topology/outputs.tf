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
    # Identity of this lab instance: what tells apart two deployments of the same scenario, whose
    # hostnames are therefore the same. Terraform supplies it with its workspace, and nothing
    # downstream depends on that: moving to separate states would only change this line
    instance = terraform.workspace
    # Border: what it NATs to the WAN (the plugin used to hardcode it)
    firewall = { nat_sources = [local.addressing.lab_range] }
    border = {
      wan_subnet = local.border_wan_dhcp ? null : cidrsubnet(var.border_wan.address, 0, 0)
      # Who may reach the lab from the WAN: empty unless the scenario says so. Without a VPN it is
      # the only way in, so the firewall of the border and of the routers both open it
      wan_allowed_sources = var.lab.border.wan_allowed_sources
      # the address it carries on each VLAN it routes. Key: <group>/<subnet>
      trunk = local.border_trunk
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
