locals {
  # transit (id 0, only with a group router) + the subnets of the lab deployed in this group
  group_subnets = {
    for group_name, group in local.active_groups : group_name => merge(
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

  subnet_cidrs = merge([
    for group_name, group in local.active_groups : {
      for subnet_name, subnet in local.group_subnets[group_name] :
      "${group_name}/${subnet_name}" => cidrsubnet(
        local.group_ranges[group_name],
        local.addressing.subnet_newbits,
        subnet.id
      )
    }
  ]...)


  # Key: <group>/<subnet>
  networks = merge([
    for group_name, group in local.active_groups : {
      for subnet_name, subnet in local.group_subnets[group_name] : "${group_name}/${subnet_name}" => {
        group     = group_name
        subnet    = subnet_name
        subnet_id = subnet.id
        vlan      = group.id * 100 + subnet.id
        cidr      = local.subnet_cidrs["${group_name}/${subnet_name}"]
        # Default gateway of the hosts on this network. The network only says which address it is: the
        # hosts that hold it (group router, border) declare it on their own NICs (vyos.tf).
        # A transit only holds the group router, whose gateway is the border on the last usable host
        # (-2: -1 is the broadcast). Everywhere else it is .1: the group router, or the border itself
        # without lab.subrouter
        gateway = cidrhost(
          local.subnet_cidrs["${group_name}/${subnet_name}"],
          var.lab.subrouter && subnet_name == "transit" ? -2 : 1
        )
        group_range = local.group_ranges[group_name]
        dhcp        = subnet.dhcp
        management  = subnet.management
        portgroup   = "${group_name}-${subnet_name}"
        vnet        = "v${group.id * 100 + subnet.id}"
      }
    }
  ]...)
}
