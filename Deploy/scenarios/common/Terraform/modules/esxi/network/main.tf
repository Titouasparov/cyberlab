terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# No uplink: the lab only reaches the outside through the border VyOS
resource "esxi_vswitch" "lab" {
  name  = var.vswitch_name
  ports = var.ports
}

resource "esxi_portgroup" "this" {
  for_each = var.portgroups

  name    = each.key
  vswitch = esxi_vswitch.lab.name
  vlan    = each.value
}

# VLAN 4095 passes every VLAN to the guest: only the border may be attached to it
resource "esxi_portgroup" "trunk" {
  name    = var.trunk_portgroup
  vswitch = esxi_vswitch.lab.name
  vlan    = 4095
}
