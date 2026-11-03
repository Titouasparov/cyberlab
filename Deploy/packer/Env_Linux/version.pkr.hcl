packer {
  required_plugins {
    proxmox  = {
      version = "~> 1"
      source  = "github.com/hashicorp/proxmox"
    }
    vmware = {
      source  = "github.com/hashicorp/vmware"
      version = ">= 1.0.0"
    }
  }
}