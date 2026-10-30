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
  insecure  = true
  username=var.proxmox.user
  password = var.proxmox.password
  ssh{
    agent = true
    username = "root"
    password = var.proxmox.password
  }
}

locals {
  linux_vms = {
    for k, v in var.linuxVMs : k => merge(v, {
      admin_user           = coalesce(v.admin_user, var.linux_defaults.admin_user)
      admin_password       = coalesce(v.admin_password, var.linux_defaults.admin_password)
      ssh_keys             = v.ssh_keys != null ? v.ssh_keys : var.linux_defaults.ssh_keys
      user_data_path       = v.user_data_path != null ? v.user_data_path : var.linux_defaults.user_data_path
      network_data_path    = v.network_data_path != null ? v.network_data_path : var.linux_defaults.network_data_path
      snippets_datastore   = coalesce(v.snippets_datastore, var.linux_defaults.snippets_datastore)
      cloud_init_datastore = coalesce(v.cloud_init_datastore, var.linux_defaults.cloud_init_datastore)
      # merge the template_vars with the defaults, if any
      template_vars        = merge(var.linux_defaults.template_vars, v.template_vars)
    })
  }
}

module "windows_vm" {
  source   = "../modules/windows_instance"
  for_each = var.windowsVMs

  # VM information
  vm_id              = each.value.vm_id
  vm_name            = each.value.vm_name
  template_id        = each.value.template_id
  data_store         = each.value.data_store

  # Scripts to run
  scripts_to_run     = each.value.scripts_to_run

  # Network configuration
  network_interfaces = each.value.network_interfaces
  ip_address         = each.value.ip_address 
  gateway            = each.value.gateway

  # Proxmox configuration
  node_name            = var.proxmox.node_name
  snippets_datastore   = each.value.snippets_datastore

  # Cloud init configuration
  cloud_init_datastore = each.value.cloud_init_datastore
  admin_username       = each.value.admin_username # cloud-init admin username
  admin_password       = each.value.admin_password # cloud-init admin password
}

module "linux-infra" {
  source = "../modules/linux_instance"
  for_each = local.linux_vms

  # Proxmox configuration
  node_name = var.proxmox.node_name
  vm_name     = each.value.vm_name
  template_id = each.value.template_id
  vm_id       = each.value.vm_id
  cpu_cores  = each.value.cpu_cores
  memory     = each.value.memory

  # Network configuration
  ip_address  = each.value.ip_address
  gateway     = each.value.gateway
  network_interfaces = each.value.network_interfaces

  # Cloud init configuration
  admin_user     = each.value.admin_user
  admin_password = each.value.admin_password
  ssh_keys       = each.value.ssh_keys
  user_data_path    = each.value.user_data_path
  network_data_path = each.value.network_data_path
  template_vars     = each.value.template_vars

  snippets_datastore   = each.value.snippets_datastore
  cloud_init_datastore = each.value.cloud_init_datastore
  }