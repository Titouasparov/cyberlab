locals {
  # Commands shared by every VyOS VM: only what Ansible needs to connect.
  # The rest of the VyOS config must not depend on the groups or subnets, otherwise changing them
  # would recreate the VMs.
  # The template keeps the default vyos/vyos account: students must not be able to log in with it
  vyos_base_commands = concat(
    [
      # The template leaves eth0 on DHCP, which would add a second address next to the static one
      "delete interfaces ethernet eth0 address 'dhcp'",
      "set service ntp server 1.pool.ntp.org",
      "set service ntp server 2.pool.ntp.org",
      "set service ssh port '22'",
      "set service ssh disable-password-authentication",
    ],
    # public keys of the vyos user, used by Ansible before the VPN is configured
    flatten([
      for index, key in var.lab.ssh_public_keys : [
        "set system login user vyos authentication public-keys key${index} key '${split(" ", key)[1]}'",
        "set system login user vyos authentication public-keys key${index} type '${split(" ", key)[0]}'",
      ]
    ]),
  )

  border = {
    border = {
      group          = null
      name           = "border"
      hostname       = "border"
      kind           = "border"
      os             = "vyos"
      role           = null
      admin_user     = var.lab.default_admin_user
      admin_password = null
      template       = "vyos"
      cpus           = var.lab.border.cpus
      memory         = var.lab.border.memory
      vm_id          = 10000
      gateway        = var.lab.border.wan_gateway
      nics = [
        { network = "wan", address = var.lab.border.wan_address, dhcp = false },
        { network = "trunk", address = null, dhcp = false },
      ]
      commands = concat(
        [
          "set system host-name 'border'",
          "set interfaces ethernet eth0 address '${var.lab.border.wan_address}'",
          "set protocols static route 0.0.0.0/0 next-hop '${var.lab.border.wan_gateway}'",
        ],
        local.vyos_base_commands,
      )
    }
  }

  # subrouter = false: the border is the gateway of every group, no router to create
  routers = var.lab.subrouter ? {
    for group_name, group in var.groups : "${group_name}/router" => {
      group = group_name
      name  = "${group_name}-router"
      # The routers all sit on the transit network with the border: they keep a distinct name
      hostname       = "${group_name}-router"
      kind           = "router"
      os             = "vyos"
      role           = null
      admin_user     = var.lab.default_admin_user
      admin_password = null
      template       = "vyos"
      cpus           = var.lab.router.cpus
      memory         = var.lab.router.memory
      vm_id          = 10000 + group.id * 100 + 1
      gateway        = local.networks["${group_name}/transit"].border_ip
      # transit first so it is eth0, then the subnets in key order
      nics = concat(
        [{ network = "${group_name}/transit", address = local.router_addresses["${group_name}/transit"], dhcp = false }],
        [
          for key, network in local.networks : { network = key, address = local.router_addresses[key], dhcp = false }
          if network.group == group_name && network.subnet != "transit"
        ],
      )
      commands = concat(
        [
          "set system host-name '${group_name}-router'",
          "set interfaces ethernet eth0 address '${local.router_addresses["${group_name}/transit"]}'",
          "set protocols static route 0.0.0.0/0 next-hop '${local.networks["${group_name}/transit"].border_ip}'",
          "set service ssh listen-address '${local.networks["${group_name}/transit"].router_ip}'",
        ],
        local.vyos_base_commands,
      )
    }
  } : {}
}
