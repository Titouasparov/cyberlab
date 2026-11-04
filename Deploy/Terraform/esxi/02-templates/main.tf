terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

provider "esxi" {
  esxi_hostname = var.esxi.esxi_host
  esxi_username = var.esxi.username
  esxi_password = var.esxi.password
}

module "template" {
  source   = "../../modules/esxi/template"
  for_each = var.templates

  name      = each.value.name
  ova_path  = abspath("${path.root}/${each.value.ova}")
  datastore = var.datastore
  network   = var.wan_network
}
