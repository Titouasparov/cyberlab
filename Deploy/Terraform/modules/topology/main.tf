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

  # The only place of the VPN addressing: cyberlab inventory and cyberlab lab-vpn read it from the facts
  vpn = {
    server_address    = "172.16.0.1/16"
    admin_subnet      = "172.16.0.0/24"
    admin_addresses   = [for admin in range(1, var.lab.vpn_admins + 1) : "172.16.0.${admin + 1}/32"]
    admin_allowed_ips = "10.0.0.0/8"
    groups = {
      for group_name, group in var.groups : group_name => {
        subnet      = "172.16.${group.id}.0/24"
        allowed_ips = "10.${group.id * 10}.0.0/16"
        addresses   = [for student in range(1, group.students + 1) : "172.16.${group.id}.${student}/32"]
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
          cidr        = "10.${group.id * 10}.0.0/24"
          router_ip   = "10.${group.id * 10}.0.1"
          border_ip   = "10.${group.id * 10}.0.254"
          group_range = "10.${group.id * 10}.0.0/16"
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
          cidr        = "10.${group.id * 10}.${subnet.id}.0/24"
          router_ip   = "10.${group.id * 10}.${subnet.id}.1"
          border_ip   = null
          group_range = "10.${group.id * 10}.0.0/16"
          dhcp        = subnet.dhcp
          portgroup   = "${group_name}-${subnet_name}"
          vnet        = "v${group.id * 100 + subnet.id}"
        }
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
      admin_password = null
      template       = "vyos"
      cpus           = var.lab.router.cpus
      memory         = var.lab.router.memory
      vm_id          = 10000 + group.id * 100 + 1
      gateway        = "10.${group.id * 10}.0.254"
      nics = concat(
        [{
          network = "${group_name}/transit"
          address = "10.${group.id * 10}.0.1/24"
        }],
        [
          for index, subnet_name in local.subnet_names : {
            network = "${group_name}/${subnet_name}"
            address = "${local.networks["${group_name}/${subnet_name}"].router_ip}/24"
          }
        ],
      )
      commands = concat(
        [
          "set system host-name '${group_name}-router'",
          "set interfaces ethernet eth0 address '10.${group.id * 10}.0.1/24'",
          "set protocols static route 0.0.0.0/0 next-hop '10.${group.id * 10}.0.254'",
          "set service ssh listen-address '10.${group.id * 10}.0.1'",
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
        admin_password = coalesce(machine.admin_password, var.lab.default_admin_password)
        template       = machine.template
        cpus           = machine.cpus
        memory         = machine.memory
        vm_id          = 10000 + group.id * 100 + machine.id
        gateway        = local.networks["${group_name}/${machine.interfaces[0].subnet}"].router_ip
        nics = [
          for index, nic in machine.interfaces : {
            network = "${group_name}/${nic.subnet}"
            address = "10.${group.id * 10}.${var.lab.subnets[nic.subnet].id}.${nic.host}/24"
          }
        ]
        commands = []
      }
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
