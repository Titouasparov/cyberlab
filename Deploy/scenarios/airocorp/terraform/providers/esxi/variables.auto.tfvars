datastore = "datastore1"
create_network = false


templates = {
  vyos                = "tpl-vyos-router"
  ubuntu-web          = "tpl-ubuntu-web"
  winserver2022       = "tpl-win2022-server"
  winEnterprise       = "tpl-win2022-enterprise"
  winserver2022-mssql = "tpl-win2022-mssql"
}

# Static WAN per workspace; a workspace left out takes its WAN from DHCP
# border_wan = {
#   esxi1 = { address = "192.168.1.50/24", gateway = "192.168.1.254" }
#   esxi2 = { address = "192.168.1.52/24", gateway = "192.168.1.254" }
# }