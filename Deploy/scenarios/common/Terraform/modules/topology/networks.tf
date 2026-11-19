locals {
  # transit (id 0, only with a group router) + the subnets of the lab deployed in this group
  group_subnets = {
    for group_name, group in var.groups : group_name => merge(
      var.lab.subrouter ? { transit = { id = 0, dhcp = null, management = false } } : {},
      {
        for subnet_name, subnet in var.lab.subnets : subnet_name => {
          id         = subnet.id
          dhcp       = subnet.dhcp
          management = subnet.management
        } if contains(coalesce(subnet.only_for_groups, [group_name]), group_name)
      },
    )
  }

  # Key: <group>/<subnet>
  networks = merge([
    for group_name, group in var.groups : {
      for subnet_name, subnet in local.group_subnets[group_name] : "${group_name}/${subnet_name}" => {
        group       = group_name
        subnet      = subnet_name
        subnet_id   = subnet.id
        vlan        = group.id * 100 + subnet.id
        cidr        = cidrsubnet(local.group_ranges[group_name], 8, subnet.id)
        router_ip   = cidrhost(cidrsubnet(local.group_ranges[group_name], 8, subnet.id), 1)
        # .254 of the transit, or .1 of the subnet when the border is the gateway of the groups
        border_ip = (
          var.lab.subrouter
          ? (subnet_name == "transit" ? cidrhost(cidrsubnet(local.group_ranges[group_name], 8, 0), 254) : null)
          : cidrhost(cidrsubnet(local.group_ranges[group_name], 8, subnet.id), 1)
        )
        group_range = local.group_ranges[group_name]
        dhcp        = subnet.dhcp
        management  = subnet.management
        portgroup   = "${group_name}-${subnet_name}"
        vnet        = "v${group.id * 100 + subnet.id}"
      }
    }
  ]...)

  # "10.10.30.1/24": address of the gateway on each network (the group router, or the border without one)
  router_addresses = { for key, network in local.networks : key => "${network.router_ip}/${split("/", network.cidr)[1]}" }
}
