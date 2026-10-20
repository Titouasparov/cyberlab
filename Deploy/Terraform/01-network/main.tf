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
  api_token = var.proxmox.token
  insecure  = true 
}

# module "networking" {
#   source = "../modules/networking"
#   host = var.host

#   zone_name = "lab"

#   for_each = var.bridges

#   node_name  = var.node_name
  
#   name       = each.value.name
#   address    = each.value.address
#   vlan_aware = each.value.vlan_aware
#   ports      = each.value.ports
#   host_vlans = each.value.host_vlans
# }

# # Install dnsmask
# resource "null_resource" "install_dnsmasq_on_proxmox" {
#   provisioner "remote-exec" {
#     inline = [
#       "apt-get update",
#       "apt-get install -y dnsmasq"
#     ]
#     connection {
#       type     = "ssh"
#       user     = "root"
#       host     = var.proxmox.host
#       password = var.proxmox.password
#     }
#   }
# }

resource "proxmox_sdn_zone_simple" "lab_zone" {
  id = "labzone"
  ipam = "pve"
}

# 2. Module VNet : appelé pour chaque réseau défini
module "sdn_networks" {
  source   = "../modules/networking"
  for_each = var.vnets

  node_name = var.proxmox.node_name
  zone_id   = proxmox_sdn_zone_simple.lab_zone.id

  name       = each.value.name
  vlan_aware = each.value.vlan_aware
  subnets    = each.value.subnets 
  host_vlans = each.value.host_vlans
  host_untagged_address = each.value.host_untagged_address
}

resource "proxmox_sdn_applier" "apply" {
  depends_on = [module.sdn_networks]
}