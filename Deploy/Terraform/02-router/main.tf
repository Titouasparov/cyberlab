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



module "vyos_router" {
  source      = "../modules/linux_instance"
  
  vm_name     = "vyos-router"
  node_name   = var.proxmox.node_name
  template_id = 400
  cpu_cores   = 2
  memory      = 2048
  vm_id = 500

  user_data_path = "./cloud-init/cloud-init.yaml"
  

  qemu_agent = false

  network_interfaces = {
    "eth0" = {
      bridge = "vmbrlab"
    }
  }

}