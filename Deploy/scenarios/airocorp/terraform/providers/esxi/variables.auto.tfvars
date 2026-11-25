datastore = "datastore1"

# Name of each template on the ESXi, imported once by common/Terraform/providers/esxi/templates
templates = {
  vyos                = "template-vyos-router"
  # ubuntu              = "template-ubuntu-server"
  ubuntu-web          = "template-ubuntu-web"
  # ubuntu-docker       = "template-ubuntu-docker"
  winserver2022       = "tpl-win2022-server"
  winEnterprise       = "tpl-win2022-enterprise"
  winserver2022-mssql = "tpl-win2022-mssql"
}

border_wan_addresses = {
  esxi1 = "192.168.1.50/24"
  esxi2 = "192.168.1.52/24"
}