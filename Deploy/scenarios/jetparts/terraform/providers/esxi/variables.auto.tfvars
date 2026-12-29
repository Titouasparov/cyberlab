datastore = "datastore1"

# false when the vSwitch and the port groups are created by hand on the ESXi
create_network = true

templates = {
  vyos          = "tpl-vyos-router"
  winserver2022 = "tpl-win2022-server"
}

# Static WAN per workspace; a workspace left out takes its WAN from DHCP
# border_wan = {
#   esxi1 = { address = "192.168.1.50/24", gateway = "192.168.1.254" }
# }
