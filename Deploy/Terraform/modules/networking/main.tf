terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}


# Ajout du vnet
resource "proxmox_sdn_vnet" "this_vnet" {
  id       = replace(var.name, "_", "") 
  zone       = var.zone_id
  vlan_aware = var.vlan_aware
}

# Sous-réseaux sans dhcp
resource "proxmox_sdn_subnet" "subnet_no_dhcp" {
  for_each = { for k, v in var.subnets : k => v if v.dhcp_range == null }

  vnet    = proxmox_sdn_vnet.this_vnet.id
  cidr    = cidrsubnet(each.value.address, 0, 0)
  gateway =  each.value.gateway
  snat    = each.value.snat 
  
}

#  Sous-réseaux avec dhcp
resource "proxmox_sdn_subnet" "subnet_with_dhcp" {
  for_each = { for k, v in var.subnets : k => v if v.dhcp_range != null }

  vnet    = proxmox_sdn_vnet.this_vnet.id
  cidr    = cidrsubnet(each.value.address, 0, 0)
  gateway = each.value.gateway
  snat    = each.value.snat 


  dhcp_range = {
    start_address = each.value.dhcp_range.start_address
    end_address   = each.value.dhcp_range.end_address
  }
}

# Ajout de proxmox sur le bridge si host_untagged_ip set
resource "proxmox_network_linux_bridge" "host_untagged_ip" {
  count = var.host_untagged_address != null ? 1 : 0

  node_name = var.node_name
  name      = proxmox_sdn_vnet.this_vnet.id
  address   = var.host_untagged_address

  depends_on = [
    proxmox_sdn_vnet.this_vnet
  ]
}

# Ajout de l'hote a des vlans si applicable
resource "proxmox_network_linux_vlan" "vlans" {
  for_each = { for v in var.host_vlans : tostring(v.vlan_id) => v }

  node_name = var.node_name
  
  name    = "${proxmox_sdn_vnet.this_vnet.id}.${each.value.vlan_id}"
  address = each.value.address
  comment = each.value.comment
}