module "topology" {
  source = "../../modules/topology"

  lab    = local.lab
  groups = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/groups.json"))
}

locals {
  lab = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/lab.json"))

  network_names = merge(
    { wan = var.wan_network, trunk = var.trunk_portgroup },
    { for key, network in module.topology.networks : key => network.portgroup },
  )
}

module "vm" {
  source   = "../../modules/esxi/vm"
  for_each = module.topology.vms

  esxi_host    = var.esxi.esxi_host
  ssh_user     = var.esxi.username
  ssh_password = var.esxi.password
  datastore    = var.datastore
  template     = var.templates[each.value.template]

  name     = each.value.name
  hostname = each.value.name
  os       = each.value.os
  cpus     = each.value.cpus
  memory   = each.value.memory

  gateway = each.value.gateway
  dns     = local.lab.dns
  nics = [
    for nic in each.value.nics : {
      network = local.network_names[nic.network]
      address = nic.address
      dhcp    = nic.dhcp
      mac     = nic.mac
    }
  ]

  commands       = each.value.commands
  admin_user     = each.value.admin_user
  admin_password = each.value.admin_password
  ssh_keys       = local.lab.ssh_public_keys
}
