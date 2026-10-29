terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

# check if user_data_path and network_data_path are set, if not we use the defaults
locals {
  use_user_data    = var.user_data_path != null
  use_network_data = var.network_data_path != null

  # if template vars are not set, we use the defaults
  template_vars = merge({
    hostname   = var.vm_name
    admin_user = var.admin_user
    admin_password = var.admin_password
    ssh_keys   = var.ssh_keys
    ip_address = var.ip_address
    gateway    = var.gateway
  }, var.template_vars)
}

# if user_data_path is set, we create a proxmox_virtual_environment_file resource for it
resource "proxmox_virtual_environment_file" "user_data" {
  count        = local.use_user_data ? 1 : 0
  content_type = "snippets"
  datastore_id = var.snippets_datastore
  node_name    = var.node_name

  source_raw {
    data      = templatefile("${path.root}/${var.user_data_path}", local.template_vars)
    file_name = "user-data-${var.vm_name}.yaml"
  }
}

# if network_data_path is set, we create a proxmox_virtual_environment_file resource for it
resource "proxmox_virtual_environment_file" "network_data" {
  count        = local.use_network_data ? 1 : 0
  content_type = "snippets"
  datastore_id = var.snippets_datastore
  node_name    = var.node_name

  source_raw {
    data      = templatefile("${path.root}/${var.network_data_path}", local.template_vars)
    file_name = "network-data-${var.vm_name}.yaml"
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
      bridge      = network_device.value.bridge
      vlan_id     = network_device.value.vlan_tag
      model       = network_device.value.model
      mac_address = network_device.value.mac_address
    }
  }

  # Cloud init
  initialization {
    datastore_id = var.cloud_init_datastore

    # If user_data_path is set, we use the proxmox_virtual_environment_file resource for it
    user_data_file_id    = one(proxmox_virtual_environment_file.user_data[*].id)
    network_data_file_id = one(proxmox_virtual_environment_file.network_data[*].id)

    dns{
      servers = ["1.1.1.1"]
    }

    # If user_data_file_id is not set
    dynamic "ip_config" {
      for_each = local.use_network_data ? [] : [1]
      content {
        ipv4 {
          address = var.ip_address
          gateway = var.ip_address == "dhcp" ? null : var.gateway
        }
      }
    }
    
    # If user_data_file_id is not set
    dynamic "user_account" {
      for_each = local.use_user_data ? [] : [1]
      content {
        username = var.admin_user
        password = var.admin_password
        keys     = var.ssh_keys
      }
    }
  }
}