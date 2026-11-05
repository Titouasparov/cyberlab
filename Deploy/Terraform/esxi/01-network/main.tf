terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

provider "esxi" {
  esxi_hostname = var.esxi.esxi_host
  esxi_username = var.esxi.username
  esxi_password = var.esxi.password
}

module "topology" {
  source = "../../modules/topology"

  lab    = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/lab.json"))
  groups = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/groups.json"))
}

module "network" {
  source = "../../modules/esxi/network"

  vswitch_name    = var.lab_vswitch
  trunk_portgroup = var.trunk_portgroup
  portgroups      = { for network in module.topology.networks : network.portgroup => network.vlan }
}
