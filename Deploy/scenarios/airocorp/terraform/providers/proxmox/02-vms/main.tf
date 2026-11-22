# Root of the airocorp lab VMs on Proxmox: it owns terraform.tfstate, and nothing outside this
# directory can plan against it. The scenario is the directory this root lives in, so lab.json and
# groups.json are read relatively instead of being selected by a variable. Everything shared with
# the other scenarios is in the proxmox/lab module: a root holds the provider, which no module can
# configure.
terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

provider "proxmox" {
  endpoint = var.proxmox.url
  insecure = true
  username = var.proxmox.user
  password = var.proxmox.password
  ssh {
    agent    = true
    username = "root"
    password = var.proxmox.password
  }
}

module "lab" {
  source = "../../../../../common/Terraform/modules/proxmox/lab"

  scenario_dir       = "${path.root}/../../../.."
  proxmox            = var.proxmox
  templates          = var.templates
  border_wan_address = var.border_wan_address
}
