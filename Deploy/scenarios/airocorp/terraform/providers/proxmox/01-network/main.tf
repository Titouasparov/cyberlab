# Root of the airocorp lab network on Proxmox: it owns terraform.tfstate, and nothing outside this
# directory can plan against it. The scenario is the directory this root lives in, so lab.json and
# groups.json are read relatively instead of being selected by a variable. Everything shared with
# the other scenarios is in the proxmox/lab_network module: a root holds the provider, which no
# module can configure.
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
  api_token = "${var.proxmox.token_id}=${var.proxmox.token}"
  insecure  = true
}

module "network" {
  source = "../../../../../common/Terraform/modules/proxmox/lab_network"

  scenario_dir = "${path.root}/../../../.."
  proxmox      = var.proxmox
}
