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

  # Key: <group>/<subnet>
  networks = merge([
    for group_name, group in local.active_groups : {
      for subnet_name, subnet in local.group_subnets[group_name] : "${group_name}/${subnet_name}" => {
        group     = group_name
        subnet    = subnet_name
        subnet_id = subnet.id
        vlan      = group.id * 100 + subnet.id
        cidr      = cidrsubnet(local.group_ranges[group_name], local.addressing.subnet_newbits, subnet.id)
        # .1 of the subnet: the address of the VM that routes for this group — the group router, or
        # the border itself without lab.subrouter. On a transit it is the router, whose own gateway
        # is the border, on the last usable host of the transit (see border_ips)
        router_ip   = cidrhost(cidrsubnet(local.group_ranges[group_name], local.addressing.subnet_newbits, subnet.id), 1)
        group_range = local.group_ranges[group_name]
        dhcp        = subnet.dhcp
        management  = subnet.management
        portgroup   = "${group_name}-${subnet_name}"
        vnet        = "v${group.id * 100 + subnet.id}"
      }
    }
  ]...)

  # "10.10.30.1/24": address a group router carries on each of its networks
  router_addresses = { for key, network in local.networks : key => "${network.router_ip}/${split("/", network.cidr)[1]}" }

  # Address the border carries on each network it routes: the last usable host of the transit when
  # the groups have their own router (-2: -1 is the broadcast), .1 of every subnet when the border is
  # the gateway itself. The keys are exactly the VLANs the border trunk carries
  border_ips = {
    for key, network in local.networks : key => cidrhost(network.cidr, var.lab.subrouter ? -2 : 1)
    if !var.lab.subrouter || network.subnet == "transit"
  }
  border_addresses = {
    for key, ip in local.border_ips : key => "${ip}/${split("/", local.networks[key].cidr)[1]}"
  }
}
