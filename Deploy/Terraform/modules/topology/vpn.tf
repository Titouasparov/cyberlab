locals {
  # 172.16.0.0/24 for the admins, 172.16.<G>.0/24 for the students of group G
  vpn = {
    server_address    = "${cidrhost(local.addressing.vpn_range, 1)}/${split("/", local.addressing.vpn_range)[1]}"
    admin_subnet      = cidrsubnet(local.addressing.vpn_range, 8, 0)
    admin_addresses   = [for admin in range(1, var.lab.vpn_admins + 1) : cidrsubnet(cidrsubnet(local.addressing.vpn_range, 8, 0), 8, admin + 1)]
    admin_allowed_ips = local.addressing.lab_range
    groups = {
      for group_name, group in var.groups : group_name => {
        subnet      = cidrsubnet(local.addressing.vpn_range, 8, group.id)
        allowed_ips = local.group_ranges[group_name]
        addresses   = [for student in range(1, group.students + 1) : cidrsubnet(cidrsubnet(local.addressing.vpn_range, 8, group.id), 8, student)]
      }
    }
  }
}
