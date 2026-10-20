terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

resource "proxmox_virtual_environment_vm" "linux_vm" {
  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id

  clone {
    vm_id = var.template_id
    full  = true
  }

  agent {
    enabled = var.qemu_agent
  }

  cpu {
    cores = var.cpu_cores
  }

  memory {
    dedicated = var.memory
  }

  dynamic "network_device" {
    for_each = var.network_interfaces
    content {
      bridge  = network_device.value.bridge
      vlan_id = network_device.value.vlan_id
      model   = network_device.value.model
    }
  }

  # Cloud init
  initialization {
    user_data_file_id = var.user_data_file_id
    network_data_file_id = var.network_data_file_id
    
    ip_config {
      ipv4 {
        address = var.ip_address != null ? var.ip_address : "dhcp"
        gateway = var.ip_address != null ? var.gateaway : null
      }
    }
    
    user_account {
      username = var.admin_user
      password = var.admin_password
      keys     = var.ssh_keys
    }
  }
}