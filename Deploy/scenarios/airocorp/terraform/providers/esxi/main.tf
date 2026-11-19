# Root of the airocorp lab on ESXi: it owns terraform.tfstate, and nothing outside this directory
# can plan against it. The scenario is the directory this root lives in, so lab.json and groups.json
# are read relatively instead of being selected by a variable.
terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# The workspace names the hypervisor, and the credentials are read from it rather than passed in:
# the state of one host can never be applied against another one
provider "esxi" {
  esxi_hostname = local.esxi.esxi_host
  esxi_username = local.esxi.username
  esxi_password = local.esxi.password
}

locals {
  esxi = var.esxi_hosts[terraform.workspace]

  scenario_dir = "${path.root}/../../.."
  groups       = jsondecode(file("${local.scenario_dir}/groups.json"))

  # Two borders of the same scenario share the LAN when it runs on several hosts, so each workspace
  # may override the WAN address of lab.json
  lab_file = jsondecode(file("${local.scenario_dir}/lab.json"))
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
  source = "../../../../common/Terraform/modules/topology"

  lab    = local.lab
  groups = local.groups
}

module "network" {
  source = "../../../../common/Terraform/modules/esxi/network"

  vswitch_name    = var.lab_vswitch
  trunk_portgroup = var.trunk_portgroup
  portgroups      = { for network in module.topology.networks : network.portgroup => network.vlan }
}

module "vm" {
  source   = "../../../../common/Terraform/modules/esxi/vm"
  for_each = module.topology.vms

  # The port groups must exist before a VM is attached to them
  depends_on = [module.network]

  esxi_host    = local.esxi.esxi_host
  ssh_user     = local.esxi.username
  ssh_password = local.esxi.password
  datastore    = var.datastore
  template     = var.templates[each.value.template]

  name     = each.value.name
  hostname = each.value.hostname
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
