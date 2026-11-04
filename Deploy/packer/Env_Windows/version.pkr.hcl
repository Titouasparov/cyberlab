packer {
  required_plugins {
    proxmox = {
      version = "~> 1"
      source  = "github.com/hashicorp/proxmox"
    }
    vmware = {
      version = ">= 1.0.0"
      source  = "github.com/hashicorp/vmware"
    }
    windows-update = {
      version = "0.18.5"
      source  = "github.com/rgl/windows-update"
    }
  }
}
