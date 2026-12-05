# Root of the airocorp lab on ESXi: it owns terraform.tfstate, and nothing outside this directory
# can plan against it. The scenario is the directory this root lives in, so lab.json and groups.json
# are read relatively instead of being selected by a variable. Everything shared with the other
# scenarios is in the esxi/lab module: a root holds the provider, which no module can configure.
terraform {
  required_providers {
    esxi = {
      source  = "josenk/esxi"
      version = "~> 1.10.3"
    }
  }
}

# The workspace names the hypervisor, and the credentials are read from it rather than passed in:
# the state of one host can never be applied against another one
locals {
  esxi = var.esxi_hosts[terraform.workspace]
}

provider "esxi" {
  esxi_hostname = local.esxi.esxi_host
  esxi_username = local.esxi.username
  esxi_password = local.esxi.password
}

module "lab" {
  source = "../../../../common/Terraform/modules/esxi/lab"

  scenario             = "airocorp"
  scenario_dir         = "${path.root}/../../.."
  esxi                 = local.esxi
  datastore            = var.datastore
  lab_vswitch          = "vSwitchAirocorp"
  trunk_portgroup      = "airocorp-trunk"
  templates            = var.templates
  border_wan_addresses = var.border_wan_addresses
}
