# Body of an ESXi root: everything a scenario root would otherwise copy. The scenario is the
# directory holding lab.json and groups.json, passed as scenario_dir; the root keeps only the
# provider configuration, which no module can own.
terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

locals {
  groups = jsondecode(file("${var.scenario_dir}/groups.json"))

  # Two borders of the same scenario share the LAN when it runs on several hosts, so each workspace
  # may override the WAN address of lab.json
  lab_file = jsondecode(file("${var.scenario_dir}/lab.json"))
  lab = merge(local.lab_file, {
    border = merge(local.lab_file.border, lookup(var.border_wan_addresses, terraform.workspace, null) == null
      ? {}
    : { wan_address = var.border_wan_addresses[terraform.workspace] })
  })

  network_names = merge(
    { wan = var.wan_network, trunk = var.trunk_portgroup },
    { for key, network in module.topology.networks : key => network.portgroup },
  )
}

module "topology" {
  source = "../../topology"

  lab         = local.lab
  groups      = local.groups
  name_prefix = var.scenario
}

module "network" {
  source = "../network"

  vswitch_name    = var.lab_vswitch
  trunk_portgroup = var.trunk_portgroup
  portgroups      = { for network in module.topology.networks : network.portgroup => network.vlan }
}

module "vm" {
  source   = "../vm"
  for_each = module.topology.vms

  # The port groups must exist before a VM is attached to them
  depends_on = [module.network]

  esxi_host    = var.esxi.esxi_host
  ssh_user     = var.esxi.username
  ssh_password = var.esxi.password
  datastore    = var.datastore
  template     = var.templates[each.value.template]

  name     = each.value.name
  hostname = each.value.hostname
  os       = each.value.os
  cpus     = each.value.cpus
  memory   = each.value.memory

  gateway = each.value.gateway
  dns     = module.topology.facts.dns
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
