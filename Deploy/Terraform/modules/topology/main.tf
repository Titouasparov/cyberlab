# No provider here: expands lab.json x groups.json into flat maps used by the proxmox and esxi stacks
#
# group id G, subnet id S :
#   group range      10.<G*10>.0.0/16
#   subnet           10.<G*10>.<S>.0/24, gateway .1 (group router)
#   transit (S = 0)  10.<G*10>.0.0/24, router .1, border .254 (only with lab.subrouter)
#   VLAN             G*100 + S
#   vm id            10000 + G*100 + machine id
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
  addressing = {
    # every group network is carved out of it; the border NATs it to the WAN
    lab_range = "10.0.0.0/8"
    vpn_range = "172.16.0.0/16"
  }

  group_ranges = { for group_name, group in var.groups : group_name => cidrsubnet(local.addressing.lab_range, 8, group.id * 10) }
}
