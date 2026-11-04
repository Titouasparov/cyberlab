terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

locals {
  evaluated_scripts = [
    for script_name in var.scripts_to_run :
    endswith(script_name, ".tftpl") ?

    # if yes we render it
    templatefile("${path.module}/scripts/${script_name}", {
      ip_address = var.ip_address
    })
    :
    # if not we copy it
    file("${path.module}/scripts/${script_name}")
  ]
}

resource "proxmox_virtual_environment_file" "cloud_init_user_data" {
  content_type = "snippets"
  datastore_id = var.snippets_datastore
  node_name    = var.node_name

  source_raw {
    data = templatefile("${path.module}/../../../lab-config/cloud-init/windows-user-data.ps1.tftpl", {
      hostname = var.vm_name
      # On passe la liste des contenus générés au master
      script_contents = local.evaluated_scripts
    })
    file_name = "setup-${var.vm_name}.ps1"
  }
}


resource "proxmox_virtual_environment_vm" "windows_vm" {
  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id

  # Template to clone
  clone {
    vm_id = var.template_id
    full  = false
  }

  cpu {
    cores = var.cpu_cores
  }

  memory {
    dedicated = var.memory
  }


  # Network configuration
  dynamic "network_device" {
    for_each = var.network_interfaces
    content {
      bridge      = network_device.value.bridge
      model       = network_device.value.model
      vlan_id     = network_device.value.vlan_tag
      mac_address = network_device.value.mac_address
    }
  }

  # Cloud init configuration
  initialization {
    datastore_id = var.cloud_init_datastore

    # user-data script
    user_data_file_id = proxmox_virtual_environment_file.cloud_init_user_data.id

    dns {
      servers = var.dns
    }

    # Changing admin's password
    user_account {
      username = var.admin_username
      password = var.admin_password
    }

    # Static ip
    ip_config {
      ipv4 {
        address = var.ip_address
        gateway = var.gateway
      }
    }
  }
}