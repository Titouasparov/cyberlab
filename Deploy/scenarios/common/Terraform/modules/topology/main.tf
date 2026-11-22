# No provider here: expands lab.json x groups.json into flat maps used by the proxmox and esxi stacks
#
# The address plan comes from lab.addressing. With its defaults, for group id G and subnet id S:
#   group range      10.<G*10>.0.0/16
#   subnet           10.<G*10>.<S>.0/24, gateway .1 (group router)
#   transit (S = 0)  10.<G*10>.0.0/24, router .1, border on the last usable host (only with lab.subrouter)
#   VLAN             G*100 + S
#   vm id            10000 + G*100 + machine id (+ the instance index, with machine count)
#   VPN students     172.16.<G>.<n>/32
#   VPN admin        172.16.0.<n + 1>/32, server 172.16.0.1
#
# Files:
#   main.tf      address plan
#   networks.tf  transit + subnets of each group
#   vpn.tf       WireGuard addressing
#   vyos.tf      border and group routers
#   machines.tf  lab machines, and the final list of VMs

locals {
  # The scenario owns its address plan: lab.addressing, with the defaults of variables.tf
  addressing = var.lab.addressing

  group_ranges = {
    for group_name, group in var.groups : group_name => cidrsubnet(
      local.addressing.lab_range, local.addressing.group_newbits, group.id * local.addressing.group_stride
    )
  }

  # A group can be restricted to some workspaces, one per hypervisor; without the attribute it is
  # deployed in all of them. The validations of var.groups keep reading the whole file, so
  # only_for_groups may still name a group that this workspace does not deploy
  active_groups = {
    for group_name, group in var.groups : group_name => group
    if group.workspaces == null || contains(group.workspaces, terraform.workspace)
  }
}
