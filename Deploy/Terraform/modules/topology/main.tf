# No provider here: expands lab.json x groups.json into flat maps used by the proxmox and esxi stacks
#
# group id G, subnet id S :
#   group range      10.<G*10>.0.0/16
#   subnet           10.<G*10>.<S>.0/24, gateway .1 (group router)
#   transit (S = 0)  10.<G*10>.0.0/24, router .1, border .254
#   VLAN             G*100 + S
#   vm id            10000 + G*100 + machine id
#   VPN students     172.16.<G>.<n>/32
#   VPN admin        172.16.0.<n + 1>/32, server 172.16.0.1

locals {
  subnet_names = sort(keys(var.lab.subnets))

  lab_range  = "10.0.0.0/8"
  vpn_subnet = "172.16.0.0/16"

  group_ranges      = { for group_name, group in var.groups : group_name => cidrsubnet(local.lab_range, 8, group.id * 10) }
  vpn_admin_subnet  = cidrsubnet(local.vpn_subnet, 8, 0)
  vpn_group_subnets = { for group_name, group in var.groups : group_name => cidrsubnet(local.vpn_subnet, 8, group.id) }

  vpn = {
    server_address    = "${cidrhost(local.vpn_subnet, 1)}/${split("/", local.vpn_subnet)[1]}"
    admin_subnet      = local.vpn_admin_subnet
    admin_addresses   = [for admin in range(1, var.lab.vpn_admins + 1) : cidrsubnet(local.vpn_admin_subnet, 8, admin + 1)]
    admin_allowed_ips = local.lab_range
    groups = {
      for group_name, group in var.groups : group_name => {
        subnet      = local.vpn_group_subnets[group_name]
        allowed_ips = local.group_ranges[group_name]
        addresses   = [for student in range(1, group.students + 1) : cidrsubnet(local.vpn_group_subnets[group_name], 8, student)]
      }
    }
  }

  networks = merge([
    for group_name, group in var.groups : merge(
      {
        "${group_name}/transit" = {
          group       = group_name
          subnet      = "transit"
          subnet_id   = 0
          vlan        = group.id * 100
          cidr        = cidrsubnet(local.group_ranges[group_name], 8, 0)
          router_ip   = cidrhost(cidrsubnet(local.group_ranges[group_name], 8, 0), 1)
          border_ip   = cidrhost(cidrsubnet(local.group_ranges[group_name], 8, 0), 254)
          group_range = local.group_ranges[group_name]
          dhcp        = null
          portgroup   = "${group_name}-transit"
          vnet        = "v${group.id * 100}"
        }
      },
      {
        for subnet_name, subnet in var.lab.subnets : "${group_name}/${subnet_name}" => {
          group       = group_name
          subnet      = subnet_name
          subnet_id   = subnet.id
          vlan        = group.id * 100 + subnet.id
          cidr        = cidrsubnet(local.group_ranges[group_name], 8, subnet.id)
          router_ip   = cidrhost(cidrsubnet(local.group_ranges[group_name], 8, subnet.id), 1)
          border_ip   = null
          group_range = local.group_ranges[group_name]
          dhcp        = subnet.dhcp
          portgroup   = "${group_name}-${subnet_name}"
          vnet        = "v${group.id * 100 + subnet.id}"
          management       = subnet.management
        } if (subnet.only_for_groups == null) ? true : contains(subnet.only_for_groups, group_name)
      },
    )
  ]...)

  # ssh public keys for the vyos user, used by Ansible to connect to the routers and border prior the vpn configuration
  ssh_commands = flatten([
    for index, key in var.lab.ssh_public_keys : [
      "set system login user vyos authentication public-keys key${index} key '${split(" ", key)[1]}'",
      "set system login user vyos authentication public-keys key${index} type '${split(" ", key)[0]}'",
    ]
  ])

  # Only what Ansible needs to connect: the rest of the VyOS config must not depend on the groups or
  # subnets, otherwise changing them would recreate the VMs.
  # The template keeps the default vyos/vyos account: students must not be able to log in with it
  common_vyos_commands = concat(
    [
      # The template leaves eth0 on DHCP, which would add a second address next to the static one
      "delete interfaces ethernet eth0 address 'dhcp'",
      "set service ntp server 1.pool.ntp.org",
      "set service ntp server 2.pool.ntp.org",
      "set service ssh port '22'",
      "set service ssh disable-password-authentication",
    ],
    local.ssh_commands,
  )

  border = {
    border = {
      group          = null
      name           = "border"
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
        { network = "wan", address = var.lab.border.wan_address },
        { network = "trunk", address = null },
      ]
      commands = concat(
        [
          "set system host-name 'border'",
          "set interfaces ethernet eth0 address '${var.lab.border.wan_address}'",
          "set protocols static route 0.0.0.0/0 next-hop '${var.lab.border.wan_gateway}'",
        ],
        local.common_vyos_commands,
      )
    }
  }

  routers = {
    for group_name, group in var.groups : "${group_name}/router" => {
      group          = group_name
      name           = "${group_name}-router"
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
      nics = concat(
        [{
          network = "${group_name}/transit"
          address = "${local.networks["${group_name}/transit"].router_ip}/${split("/", local.networks["${group_name}/transit"].cidr)[1]}"
        }],
        [
          for index, subnet in local.networks : {
            network = "${group_name}/${subnet.subnet}"
            address = "${cidrhost(subnet.cidr,1)}/${split("/",subnet.cidr)[1]}"
          } if subnet.group == group_name && subnet.subnet != "transit" # add the transite first so it is eth0
        ],
      )
      commands = concat(
        [
          "set system host-name '${group_name}-router'",
          "set interfaces ethernet eth0 address '${local.networks["${group_name}/transit"].router_ip}/${split("/", local.networks["${group_name}/transit"].cidr)[1]}'",
          "set protocols static route 0.0.0.0/0 next-hop '${local.networks["${group_name}/transit"].border_ip}'",
          "set service ssh listen-address '${local.networks["${group_name}/transit"].router_ip}'",
        ],
        local.common_vyos_commands,
      )
    }
  }

  machines = merge([
    for group_name, group in var.groups : {
      for machine_name, machine in var.lab.machines : "${group_name}/${machine_name}" => {
        group          = group_name
        name           = "${group_name}-${machine_name}"
        kind           = "machine"
        os             = machine.os
        role           = machine.role
        admin_user     = coalesce(machine.admin_user, var.lab.default_admin_user)
        admin_password = coalesce(machine.admin_password, var.lab.default_admin_password)
        template       = machine.template
        cpus           = machine.cpus
        memory         = machine.memory
        vm_id          = 10000 + group.id * 100 + machine.id
        gateway        = local.networks["${group_name}/${machine.interfaces[0].subnet}"].router_ip
        nics = [
          for index, nic in machine.interfaces : {
            network = "${group_name}/${nic.subnet}"
            address = "${cidrhost(local.networks["${group_name}/${nic.subnet}"].cidr, nic.host)}/${split("/", local.networks["${group_name}/${nic.subnet}"].cidr)[1]}"
          }
        ]
        commands = []
      } if (machine.only_for_groups == null) ? true: contains(machine.only_for_groups, group_name) 
    }
  ]...)

  # merge() would fail on objects of different types if the lists were left untyped
  vms = {
    for key, vm in merge(local.border, local.routers, local.machines) : key => merge(vm, {
      group          = try(tostring(vm.group), null)
      role           = try(tostring(vm.role), null)
      admin_password = try(tostring(vm.admin_password), null)
      commands       = tolist(vm.commands)
      nics           = tolist(vm.nics)
    })
  }
}
