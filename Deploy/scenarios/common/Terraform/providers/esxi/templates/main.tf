terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# Same workspaces as the lab roots: the templates have to be imported on each host
locals {
  esxi = var.esxi_hosts[terraform.workspace]
}

provider "esxi" {
  esxi_hostname = local.esxi.esxi_host
  esxi_username = local.esxi.username
  esxi_password = local.esxi.password
}

module "template" {
  source   = "../../../modules/esxi/template"
  for_each = var.templates

  name      = each.value.name
  ova_path  = abspath("${path.root}/${each.value.ova}")
  datastore = var.datastore
  network   = var.wan_network
}
