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

module "topology" {
  source = "../../../../../common/Terraform/modules/topology"

  lab    = jsondecode(file("${path.root}/../../../../lab.json"))
  groups = jsondecode(file("${path.root}/../../../../groups.json"))
}

# VLAN aware without IP: the border attached without tag acts as the trunk
module "lab_bridge" {
  source = "../../../../../common/Terraform/modules/proxmox/networking/bridges"

  node_name  = var.proxmox.node_name
  host       = var.proxmox.host
  name       = var.lab_bridge
  address    = null
  vlan_aware = true
  snat       = false
}

# Destroyed after the zone and the vnets, and before the bridge: Proxmox cannot reload its network
# while the bridge of a zone is gone and the removal of this zone is not applied
resource "proxmox_sdn_applier" "finalizer" {
  depends_on = [module.lab_bridge]

  on_create  = false
  on_destroy = true
}

resource "proxmox_sdn_zone_vlan" "lab_zone" {
  depends_on = [proxmox_sdn_applier.finalizer]

  id     = var.zone_id
  ipam   = "pve"
  bridge = var.lab_bridge
}

module "sdn_networks" {
  source   = "../../../../../common/Terraform/modules/proxmox/networking/vnets"
  for_each = module.topology.networks

  node_name = var.proxmox.node_name
  zone_id   = proxmox_sdn_zone_vlan.lab_zone.id
  name      = each.value.vnet
  tag       = each.value.vlan
  subnets = {
    "subnet" = {
      address = each.value.cidr
    }
  }
}

resource "terraform_data" "sdn_objects" {
  input = keys(module.topology.networks)
}

# Only runs when replaced: without the trigger, a new group would stay pending on Proxmox
resource "proxmox_sdn_applier" "apply" {
  depends_on = [module.sdn_networks]

  on_destroy = false

  lifecycle {
    replace_triggered_by = [terraform_data.sdn_objects]
  }
}
