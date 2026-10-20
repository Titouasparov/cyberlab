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
  }
}


module "windows-infra" {
  source = "../modules/windows_instance"
  for_each = var.windowsVMs

  target_node = var.proxmox.node_name
  vm_name     = each.value.vm_name
  scripts_to_run = each.value.scripts_to_run
  template_id = each.value.template_id

  network_name      = each.value.bridge

  admin_username = "Admin"
  admin_password = "MonSuperMegaPassword2028!"

  ip_address = each.value.ip_address
  gateway    = "192.168.1.254"
}