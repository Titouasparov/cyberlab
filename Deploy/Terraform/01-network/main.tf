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



resource "proxmox_sdn_zone_vlan" "lab_zone" {
  depends_on = [ module.bridges ]
  id = "vlabzone"
  ipam = "pve"
  bridge = var.lab_bridge_name
}


# for each vnet (vlan subnet)
module "sdn_networks" {
  depends_on = [ proxmox_sdn_zone_vlan.lab_zone ]
  source   = "../modules/networking/vnets"
  for_each = var.vnets

  node_name = var.proxmox.node_name
  zone_id   = proxmox_sdn_zone_vlan.lab_zone.id

  name       = each.value.name
  vlan_aware = each.value.vlan_aware
  tag        = each.value.tag
  subnets    = each.value.subnets 
  host_vlans = each.value.host_vlans
}

resource "proxmox_sdn_applier" "apply" {
  depends_on = [module.sdn_networks]
}