terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# Same workspaces as the lab roots: the templates have to be imported on each host
locals {
  esxi = var.esxi_hosts[terraform.workspace]
  templates = { for k, v in var.templates : k => {
    name = v.name
    ova = coalesce(v.ova, "${var.template_dir_path}/${v.name}/${v.name}.ova")
  }}
}

provider "esxi" {
  esxi_hostname = local.esxi.esxi_host
  esxi_username = local.esxi.username
  esxi_password = local.esxi.password
}

resource "esxi_guest" "template" {
  for_each       = local.templates
  guest_name     = each.value.name
  disk_store     = var.datastore
  ovf_source     = each.value.ova
  boot_firmware  = "efi"
  boot_disk_type = "thin"
  power          = "off"

  network_interfaces {
    virtual_network = var.wan_network
  }
}