terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

provider "proxmox" {
  endpoint  = var.proxmox.url
  api_token = "${var.proxmox.token_id}=${var.proxmox.token}"
  insecure  = true 
}


module "bridges" {
  source = "../modules/networking/bridges"
  for_each = var.bridges

  node_name = var.proxmox.node_name
  host = var.proxmox.host
  name = each.key
  address = each.value.address
  vlan_aware = each.value.vlan_aware
  snat = each.value.snat
}

 resource "proxmox_sdn_zone_simple" "lab_zone" {
  count = var.zone_config.type == "simple" ? 1 : 0
   id = "labzone"
   ipam = "pve"
 }

resource "proxmox_sdn_zone_vlan" "lab_zone" {
  count = var.zone_config.type == "vlan" ? 1 : 0
  depends_on = [ module.bridges ]
  id = "vlabzone"
  ipam = "pve"
  bridge = var.lab_bridge_name
}

# to know what zone was chosen and get its id
locals {
  active_zone_id = var.zone_config.type == "vlan" ? proxmox_sdn_zone_vlan.lab_zone[0].id : proxmox_sdn_zone_simple.lab_zone[0].id
}

# for each vnet (vlan subnet)
module "sdn_networks" {
  depends_on = [ local.active_zone_id]
  source   = "../modules/networking/vnets"
  for_each = var.vnets

  node_name = var.proxmox.node_name
  zone_id   = local.active_zone_id

  name       = each.value.name
  vlan_aware = each.value.vlan_aware
  tag        = each.value.tag
  subnets    = each.value.subnets 
  host_vlans = each.value.host_vlans
}

resource "proxmox_sdn_applier" "apply" {
  depends_on = [module.sdn_networks]
}