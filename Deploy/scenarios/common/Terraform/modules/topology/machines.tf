locals {
  # One entry per instance of each machine, identical in every group: a machine with count = N
  # yields <name>01 .. <name>NN, each with its own id and its own static hosts. count = 1 (the
  # default) keeps the name of the lab.json entry, so a machine without count is untouched
  machine_instances = merge([
    for machine_name, machine in var.lab.machines : {
      for index in range(machine.count) :
      (machine.count == 1 ? machine_name : format("%s%02d", machine_name, index + 1)) => merge(machine, {
        id = machine.id + index
        interfaces = [
          for nic in machine.interfaces : merge(nic, { host = nic.host == null ? null : nic.host + index })
        ]
      })
    }
  ]...)

  # Key: <group>/<machine>. A machine is only deployed in the groups of its only_for_groups
  machines = merge([
    for group_name, group in local.active_groups : {
      for machine_name, machine in local.machine_instances : "${group_name}/${machine_name}" => {
        group = group_name
        name  = "${group_name}-${machine_name}" # will be the ansible hostname
        # Unique on the hypervisor, while the guest keeps the short name the students see: each
        # group has its own VLANs and its own AD domain, so dc01 may exist once per group
        hostname       = machine_name # will be the machine hostname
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
            # null with a pure DHCP lease: the address is only known at boot
            address = nic.host == null ? null : "${cidrhost(local.networks["${group_name}/${nic.subnet}"].cidr, nic.host)}/${split("/", local.networks["${group_name}/${nic.subnet}"].cidr)[1]}"
            dhcp    = nic.dhcp
          }
        ]
        commands = []
      } if contains(coalesce(machine.only_for_groups, [group_name]), group_name)
    }
  ]...)

  # Border, routers and machines in one map.
  # merge() would fail on objects of different types if the lists were left untyped
  vms = {
    for key, vm in merge(local.border, local.routers, local.machines) : key => merge(vm, {
      group          = try(tostring(vm.group), null)
      role           = try(tostring(vm.role), null)
      admin_password = try(tostring(vm.admin_password), null)
      commands       = tolist(vm.commands)
      # Fixed MAC of each NIC, derived from <workspace>/<vm name>/<nic index>, within the range VMware
      # allows for static addresses (00:50:56:00-3f:xx:xx). Both stacks pin it on every NIC: netplan finds
      # the Linux NICs by MAC, VyOS pins each ethN name to it (hw-id), the DHCP server reserves the
      # addresses on it, and a MAC is known before the VM exists, so it can be reserved upstream.
      # The workspace is part of the seed because two hypervisors share the WAN: without it their borders,
      # both named "border", would take the same MAC. Renaming a workspace recreates its VMs
      nics = tolist([
        for index, nic in vm.nics : merge(nic, {
          mac = format(
            "00:50:56:%02x:%s:%s",
            parseint(substr(sha256("${terraform.workspace}/${vm.name}/${index}"), 0, 2), 16) % 64,
            substr(sha256("${terraform.workspace}/${vm.name}/${index}"), 2, 2),
            substr(sha256("${terraform.workspace}/${vm.name}/${index}"), 4, 2),
          )
        })
      ])
    })
  }
}
