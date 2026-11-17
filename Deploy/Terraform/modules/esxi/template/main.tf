terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# Imports the OVA once. The VM stays powered off and is only used as a clone source
resource "esxi_guest" "template" {
  guest_name     = var.name
  disk_store     = var.datastore
  ovf_source     = var.ova_path
  boot_firmware  = var.boot_firmware
  boot_disk_type = "thin"
  power          = "off"

  network_interfaces {
    virtual_network = var.network
  }
}
