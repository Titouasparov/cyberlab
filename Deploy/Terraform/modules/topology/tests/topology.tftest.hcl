variables {
  groups = {
    alpha = { id = 1, students = 2 }
    bravo = { id = 2, students = 3 }
  }
  lab = {
    default_admin_user     = "admin-test"
    default_admin_password = "default-test"
    border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
    ssh_public_keys        = ["ssh-ed25519 AAAATEST cle-test"]
    subnets = {
      dmz   = { id = 20, dhcp = { start = 100, stop = 200 } }
      intra = { id = 30 }
    }
    machines = {
      web = {
        id         = 10
        os         = "linux"
        template   = "ubuntu"
        role       = "web"
        interfaces = [{ subnet = "dmz", host = 10 }, { subnet = "intra", host = 11 }]
      }
    }
  }
}

run "expands_addressing" {
  command = apply

  assert {
    condition     = length(output.networks) == 6
    error_message = "Expected transit + 2 subnets for each of the 2 groups"
  }
  assert {
    condition     = output.networks["bravo/dmz"].cidr == "10.20.20.0/24" && output.networks["bravo/dmz"].vlan == 220
    error_message = "Wrong subnet or VLAN for bravo/dmz"
  }
  assert {
    condition     = output.networks["alpha/transit"].vlan == 100 && output.networks["alpha/transit"].vnet == "v100"
    error_message = "Wrong transit VLAN"
  }
  assert {
    condition     = length(output.vms) == 5
    error_message = "Expected the border, 2 routers and 2 machines"
  }
  assert {
    condition     = output.vms["bravo/web"].nics[0].address == "10.20.20.10/24" && output.vms["bravo/web"].gateway == "10.20.20.1"
    error_message = "Wrong machine address"
  }
  assert {
    condition     = output.vms["bravo/web"].vm_id == 10210
    error_message = "Wrong VM id"
  }
  assert {
    condition     = output.facts.vms["bravo/web"].role == "web" && output.facts.vms["border"].role == null
    error_message = "Wrong role in the facts"
  }
}

# A router on the trunk could reach the VLANs of the other groups
run "password_of_a_machine_replaces_the_default" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20 } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "dmz", host = 10 }] }
        db  = { id = 11, os = "linux", template = "ubuntu", admin_password = "own-test", interfaces = [{ subnet = "dmz", host = 11 }] }
      }
    }
  }

  assert {
    condition     = output.facts.vms["alpha/web"].admin_password == "default-test" && output.facts.vms["alpha/db"].admin_password == "own-test"
    error_message = "Wrong machine password"
  }
  assert {
    condition     = output.facts.vms["border"].admin_password == null
    error_message = "VyOS has no admin password"
  }
  assert {
    condition     = output.facts.admin_user == "admin-test"
    error_message = "Wrong admin user"
  }
}

run "exposes_the_vpn_addressing" {
  command = apply

  assert {
    condition     = output.facts.vpn.groups["bravo"].subnet == "172.16.2.0/24" && output.facts.vpn.groups["bravo"].allowed_ips == "10.20.0.0/16"
    error_message = "Wrong VPN range for bravo"
  }
  assert {
    condition     = output.facts.vpn.groups["bravo"].addresses == ["172.16.2.1/32", "172.16.2.2/32", "172.16.2.3/32"]
    error_message = "Expected one VPN address per student"
  }
}

run "one_vpn_address_per_admin" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      vpn_admins             = 3
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20 } }
      machines               = {}
    }
  }

  assert {
    condition     = output.facts.vpn.admin_addresses == ["172.16.0.2/32", "172.16.0.3/32", "172.16.0.4/32"]
    error_message = "Wrong admin addresses"
  }
}

run "one_vpn_admin_by_default" {
  command = apply

  assert {
    condition     = output.facts.vpn.admin_addresses == ["172.16.0.2/32"]
    error_message = "Expected one admin by default"
  }
}

run "only_the_border_uses_the_trunk" {
  command = apply

  assert {
    condition     = [for nic in output.vms["border"].nics : nic.network] == ["wan", "trunk"]
    error_message = "Wrong border NICs"
  }
  assert {
    condition     = [for nic in output.vms["alpha/router"].nics : nic.network] == ["alpha/transit", "alpha/dmz", "alpha/intra"]
    error_message = "Wrong router NICs"
  }
}

run "bootstrap_keeps_ssh_closed_to_passwords" {
  command = apply

  assert {
    condition = alltrue([
      contains(output.vms["border"].commands, "set service ssh disable-password-authentication"),
      contains(output.vms["alpha/router"].commands, "set service ssh disable-password-authentication"),
      contains(output.vms["alpha/router"].commands, "set interfaces ethernet eth0 address '10.10.0.1/24'"),
      contains(output.vms["border"].commands, "delete interfaces ethernet eth0 address 'dhcp'"),
      contains(output.vms["alpha/router"].commands, "delete interfaces ethernet eth0 address 'dhcp'"),
    ])
    error_message = "Wrong bootstrap config"
  }
}

# Any change in the commands recreates the VM on ESXi: adding a group must not touch the border,
# and adding a subnet must not change what the routers receive through cloud-init
run "baseline" {
  command = apply
}

run "bootstrap_does_not_depend_on_groups_or_subnets" {
  command = apply
  variables {
    groups = {
      alpha   = { id = 1, students = 2 }
      bravo   = { id = 2, students = 3 }
      charlie = { id = 3, students = 1 }
    }
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = ["ssh-ed25519 AAAATEST cle-test"]
      subnets = {
        dmz   = { id = 20, dhcp = { start = 100, stop = 200 } }
        intra = { id = 30 }
        new   = { id = 40 }
      }
      machines = {}
    }
  }

  assert {
    condition     = output.vms["border"].commands == run.baseline.vms["border"].commands
    error_message = "Adding a group or a subnet changes the border bootstrap"
  }
  assert {
    condition     = output.vms["border"].nics == run.baseline.vms["border"].nics
    error_message = "Adding a group or a subnet changes the border NICs"
  }
  assert {
    condition     = output.vms["alpha/router"].commands == run.baseline.vms["alpha/router"].commands
    error_message = "Adding a group or a subnet changes the router bootstrap"
  }
}

run "rejects_duplicate_group_ids" {
  command = plan
  variables {
    groups = {
      alpha = { id = 1, students = 2 }
      bravo = { id = 1, students = 2 }
    }
  }
  expect_failures = [var.groups]
}

run "rejects_router_rule_on_unknown_subnet" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      router                 = { students_can_reach = ["nope"] }
      subnets                = { dmz = { id = 20 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

run "rejects_too_many_students" {
  command = plan
  variables {
    groups = {
      alpha = { id = 1, students = 6 }
    }
  }
  expect_failures = [var.groups]
}

run "rejects_unknown_subnet" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20 } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "nope", host = 10 }] }
      }
    }
  }
  expect_failures = [var.lab]
}

run "rejects_machine_outside_the_groups_of_its_subnet" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20, only_for_groups = ["alpha"] } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "dmz", host = 10 }] }
      }
    }
  }
  expect_failures = [var.lab]
}

run "rejects_unknown_group_in_only_for_groups" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20, only_for_groups = ["aplha"] } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "dmz", host = 10 }], only_for_groups = ["aplha"] }
      }
    }
  }
  expect_failures = [var.lab]
}

run "dhcp_interfaces" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { intra = { id = 30, dhcp = { start = 100, stop = 200 } } }
      machines = {
        wks = {
          id         = 10
          os         = "windows"
          template   = "win"
          interfaces = [{ subnet = "intra", host = 50, dhcp = true }, { subnet = "intra", dhcp = true }]
        }
        srv = { id = 11, os = "linux", template = "ubuntu", interfaces = [{ subnet = "intra", host = 10 }] }
      }
    }
  }

  assert {
    condition = (
      output.vms["alpha/wks"].nics[0].dhcp == true && output.vms["alpha/wks"].nics[0].address == "10.10.30.50/24" &&
      output.vms["alpha/wks"].nics[1].dhcp == true && output.vms["alpha/wks"].nics[1].address == null
    )
    error_message = "A reservation keeps its address, a pure lease has none"
  }
  assert {
    condition     = output.vms["alpha/srv"].nics[0].dhcp == false && output.vms["alpha/srv"].nics[0].address == "10.10.30.10/24"
    error_message = "A host without dhcp stays static"
  }
  # Must stay the formula of the ESXi vm module, or the Linux VMs already deployed get a new MAC
  assert {
    condition = output.vms["alpha/srv"].nics[0].mac == format(
      "00:50:56:%02x:%s:%s",
      parseint(substr(sha256("alpha-srv/0"), 0, 2), 16) % 64,
      substr(sha256("alpha-srv/0"), 2, 2),
      substr(sha256("alpha-srv/0"), 4, 2),
    )
    error_message = "The MAC is derived from <vm name>/<nic index>"
  }
  assert {
    condition = (
      output.vms["alpha/wks"].nics[0].mac != output.vms["alpha/wks"].nics[1].mac &&
      output.vms["alpha/router"].nics[1].mac == format(
        "00:50:56:%02x:%s:%s",
        parseint(substr(sha256("alpha-router/1"), 0, 2), 16) % 64,
        substr(sha256("alpha-router/1"), 2, 2),
        substr(sha256("alpha-router/1"), 4, 2),
      ) &&
      length(distinct([for nic in output.vms["border"].nics : nic.mac])) == 2
    )
    error_message = "One MAC per NIC, VyOS included (VyOS pins its interface names to them)"
  }
}

run "rejects_interface_without_host_or_dhcp" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { intra = { id = 30, dhcp = { start = 100, stop = 200 } } }
      machines               = { wks = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "intra" }] } }
    }
  }
  expect_failures = [var.lab]
}

run "rejects_dhcp_on_subnet_without_range" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { intra = { id = 30 } }
      machines               = { wks = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "intra", dhcp = true }] } }
    }
  }
  expect_failures = [var.lab]
}

run "rejects_host_inside_the_dhcp_range" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { intra = { id = 30, dhcp = { start = 100, stop = 200 } } }
      machines               = { wks = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "intra", host = 150, dhcp = true }] } }
    }
  }
  expect_failures = [var.lab]
}

# subrouter = false: the border is the gateway of every group, no transit network and no router VM
run "a_lab_without_a_subrouter_is_routed_by_the_border" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      subrouter              = false
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = ["ssh-ed25519 AAAATEST cle-test"]
      subnets                = { dmz = { id = 20, dhcp = { start = 100, stop = 200 } } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", role = "web", interfaces = [{ subnet = "dmz", host = 10 }] }
      }
    }
  }

  assert {
    condition     = keys(output.networks) == ["alpha/dmz", "bravo/dmz"]
    error_message = "Without a subrouter there is no transit network"
  }
  assert {
    condition     = length([for key, vm in output.vms : key if vm.kind == "router"]) == 0
    error_message = "Without a subrouter there is no router VM"
  }
  assert {
    condition     = output.networks["bravo/dmz"].border_ip == "10.20.20.1" && output.networks["bravo/dmz"].router_ip == "10.20.20.1"
    error_message = "The border must hold .1 of the subnet of each group"
  }
  assert {
    condition     = output.vms["bravo/web"].gateway == "10.20.20.1" && output.vms["bravo/web"].nics[0].address == "10.20.20.10/24"
    error_message = "Wrong gateway or address for a machine routed by the border"
  }
  assert {
    condition     = [for nic in output.vms["border"].nics : nic.network] == ["wan", "trunk"]
    error_message = "The NICs of the border must not depend on lab.subrouter"
  }
  assert {
    condition     = output.vms["border"].commands == run.baseline.vms["border"].commands
    error_message = "lab.subrouter changes the border bootstrap"
  }
}

# Without a router, the subnets of a group share one border zone: nothing would filter between them
run "rejects_several_subnets_without_a_subrouter" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      subrouter              = false
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20 }, intra = { id = 30 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# These rules are applied by the group router, which does not exist any more
run "rejects_router_rules_without_a_subrouter" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      subrouter              = false
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      router                 = { students_can_reach = ["dmz"] }
      subnets                = { dmz = { id = 20 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}
