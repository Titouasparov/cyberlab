locals {
  # Commands shared by every VyOS VM: only what Ansible needs to connect.
  # The rest of the VyOS config must not depend on the groups or subnets, otherwise changing them
  # would recreate the VMs.
  # The template keeps the default vyos/vyos account: students must not be able to log in with it
  vyos_base_commands = concat(
    [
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

  # Networks the border routes: the transit of each group, or every subnet without lab.subrouter.
  # It is their gateway, so it holds the gateway address on each. Key: <group>/<subnet>, exactly the
  # VLANs of its trunk
  border_trunk = {
    for key, network in local.networks : key => "${network.gateway}/${split("/", network.cidr)[1]}"
    if !var.lab.subrouter || network.subnet == "transit"
  }

  # A group router holds the gateway of each subnet of its group, and .1 of its transit, whose
  # gateway is the border. Key: <group>/<subnet>
  router_addresses = {
    for key, network in local.networks : key => format(
      "%s/%s",
      network.subnet == "transit" ? cidrhost(network.cidr, 1) : network.gateway,
      split("/", network.cidr)[1],
    ) if var.lab.subrouter
  }

  border_wan_dhcp = var.border_wan == null

  border = {
    border = {
      group = null
      # Namespaced so two scenarios on one ESXi do not fight over a single "border" VM / datastore dir.
      # Empty prefix keeps the legacy "border" name (proxmox callers that pass no name_prefix)
      name           = var.name_prefix == "" ? "border" : "${var.name_prefix}-border"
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
      gateway        = try(var.border_wan.gateway, null)
      nics = [
        { network = "wan", address = try(var.border_wan.address, null), dhcp = local.border_wan_dhcp },
        { network = "trunk", address = null, dhcp = false },
      ]
      commands = concat(
        ["set system host-name 'border'"],
        local.border_wan_dhcp ? ["set interfaces ethernet eth0 address 'dhcp'"] : [
          "set interfaces ethernet eth0 address '${var.border_wan.address}'",
          "set protocols static route 0.0.0.0/0 next-hop '${var.border_wan.gateway}'",
          "delete interfaces ethernet eth0 address 'dhcp'",
        ],
        local.vyos_base_commands,
      )
    }
  }

  # subrouter = false: the border is the gateway of every group, no router to create
  routers = var.lab.subrouter ? {
    for group_name, group in local.active_groups : "${group_name}/router" => {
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
      gateway        = local.networks["${group_name}/transit"].gateway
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
          "set protocols static route 0.0.0.0/0 next-hop '${local.networks["${group_name}/transit"].gateway}'",
          "set service ssh listen-address '${split("/", local.router_addresses["${group_name}/transit"])[0]}'",
          "delete interfaces ethernet eth0 address 'dhcp'",
        ],
        local.vyos_base_commands,
      )
    }
  } : {}
}
