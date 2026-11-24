locals {
  group_vpn_subnets = { for group_name, group in local.active_groups : group_name => cidrsubnet(local.addressing.vpn_range, local.addressing.vpn_group_newbits, group.id) }
  admin_vpn_subnet  = cidrsubnet(local.addressing.vpn_range, local.addressing.vpn_group_newbits, 0)

  # With the default vpn_range and newbits: 172.16.0.0/24 for the admins, 172.16.<G>.0/24 for the
  # students of group G, and a /32 per peer.
  # `enabled` travels inside the object: one field answers "is there a VPN" for every consumer,
  # which never has to tell a null from a missing key. The addresses are derived either way, since
  # they only depend on the address plan; `enabled` is what says whether anything uses them
  vpn = {
    enabled           = var.lab.border.vpn.enabled
    server_address    = "${cidrhost(local.addressing.vpn_range, 1)}/${split("/", local.addressing.vpn_range)[1]}"
    admin_subnet      = local.admin_vpn_subnet
    admin_addresses   = [for admin in range(1, var.lab.border.vpn.admin_count + 1) : cidrsubnet(local.admin_vpn_subnet, local.addressing.vpn_peer_newbits, admin + 1)]
    admin_allowed_ips = local.addressing.lab_range
    groups = {
      for group_name, group in local.active_groups : group_name => {
        subnet      = local.group_vpn_subnets[group_name]
        allowed_ips = local.group_ranges[group_name]
        addresses   = [for student in range(1, group.students + 1) : cidrsubnet(local.group_vpn_subnets[group_name], local.addressing.vpn_peer_newbits, student)]
      }
    }
  }
}
