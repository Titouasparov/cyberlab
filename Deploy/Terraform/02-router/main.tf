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


resource "proxmox_virtual_environment_file" "vyos_user_data" {
  content_type = "snippets"
  datastore_id = "local"
  node_name    = var.proxmox.node_name

  source_file {
    path = "./cloud-init/cloud-init.yaml"
    file_name = "vyos-router-config.yaml"
  }
}


module "vyos_router" {
  source      = "../modules/linux_instance"
  
  vm_name     = "vyos-router"
  node_name   = var.proxmox.node_name
  template_id = 400
  cpu_cores   = 2
  memory      = 2048
  vm_id = 500

  qemu_agent = false

  network_interfaces = [
    { bridge = "vmbrlab" }#, {bridge = "vndmz"}, {bridge = "vnintra"}
  ]

  # no credentials (does not work with vyos it has to be changed in packer or ansible)
  user_data_file_id = proxmox_virtual_environment_file.vyos_user_data.id
}