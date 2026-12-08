datastore = "datastore1"


templates = {
  vyos                = "tpl-vyos-router"
  ubuntu-web          = "tpl-ubuntu-web"
  winserver2022       = "tpl-win2022-server"
  winEnterprise       = "tpl-win2022-enterprise"
  winserver2022-mssql = "tpl-win2022-mssql"
}


border_wan_addresses = {
  esxi1 = "192.168.1.50/24"
  esxi2 = "192.168.1.52/24"
}