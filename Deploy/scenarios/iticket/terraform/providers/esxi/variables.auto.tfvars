datastore = "datastore1"



# Name of each template on the ESXi, imported once by common/Terraform/providers/esxi/templates
templates = {
  ubuntu-docker = "tpl-ubuntu-docker",
  "vyos"        = "tpl-vyos-router",
}

# Static WAN per workspace; a workspace left out takes its WAN from DHCP
# border_wan = {
#   esxi1 = { address = "192.168.1.51/24", gateway = "192.168.1.254" }
# }
