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
  # with a subrouter the border is only on the transits, at .254
  assert {
    condition     = keys(output.facts.border.trunk) == ["alpha/transit", "bravo/transit"]
    error_message = "With a subrouter the border trunk must carry only the transits"
  }
  assert {
    condition     = output.facts.border.trunk["bravo/transit"] == "10.20.0.254/24"
    error_message = "The border must hold .254 of each transit"
  }
  assert {
    condition     = output.facts.border.wan_subnet == "192.168.1.0/24"
    error_message = "The WAN subnet must be the network of border.wan_address"
  }
  assert {
    condition     = output.facts.instance == terraform.workspace
    error_message = "The facts must name the lab instance they come from"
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
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1", vpn = { admin_count = 3 } }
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
      parseint(substr(sha256("${terraform.workspace}/alpha-srv/0"), 0, 2), 16) % 64,
      substr(sha256("${terraform.workspace}/alpha-srv/0"), 2, 2),
      substr(sha256("${terraform.workspace}/alpha-srv/0"), 4, 2),
    )
    error_message = "The MAC is derived from <workspace>/<vm name>/<nic index>"
  }
  assert {
    condition = (
      output.vms["alpha/wks"].nics[0].mac != output.vms["alpha/wks"].nics[1].mac &&
      output.vms["alpha/router"].nics[1].mac == format(
        "00:50:56:%02x:%s:%s",
        parseint(substr(sha256("${terraform.workspace}/alpha-router/1"), 0, 2), 16) % 64,
        substr(sha256("${terraform.workspace}/alpha-router/1"), 2, 2),
        substr(sha256("${terraform.workspace}/alpha-router/1"), 4, 2),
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
    condition     = output.networks["bravo/dmz"].router_ip == "10.20.20.1" && output.facts.border.trunk["bravo/dmz"] == "10.20.20.1/24"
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

# Several subnets without a group router: the border routes them all and filters between them
# inside the zone of each group, so the policy of the lab still applies
run "a_flat_lab_can_hold_several_subnets" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      subrouter              = false
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 20 }, intra = { id = 30 } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "dmz", host = 10 }] }
        db  = { id = 11, os = "linux", template = "ubuntu", interfaces = [{ subnet = "intra", host = 10 }] }
      }
    }
  }

  assert {
    condition     = keys(output.networks) == ["alpha/dmz", "alpha/intra", "bravo/dmz", "bravo/intra"]
    error_message = "Every subnet of every group must exist, with no transit"
  }
  # The trunk carries them all: these keys are what the border builds a zone member from
  assert {
    condition     = keys(output.facts.border.trunk) == ["alpha/dmz", "alpha/intra", "bravo/dmz", "bravo/intra"]
    error_message = "Without a group router the border must carry every subnet of every group"
  }
  assert {
    condition     = output.facts.border.trunk["alpha/intra"] == "10.10.30.1/24" && output.facts.border.trunk["bravo/dmz"] == "10.20.20.1/24"
    error_message = "The border must hold .1 of each subnet it routes"
  }
  assert {
    condition     = length([for key, vm in output.vms : key if vm.kind == "router"]) == 0
    error_message = "Without a subrouter there is no router VM"
  }
  # Two machines in two subnets of the same group, both routed by the border
  assert {
    condition     = output.vms["alpha/web"].gateway == "10.10.20.1" && output.vms["alpha/db"].gateway == "10.10.30.1"
    error_message = "Each machine takes the border address of its own subnet as its gateway"
  }
}

# These rules are applied by the group router: without one, nothing would hold them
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

# The address plan belongs to the scenario, not to the module: a lab can pack 16 groups of 16
# subnets into a /16 by dropping the readable stride of the defaults
run "the_scenario_owns_its_address_plan" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing = {
        lab_range      = "10.128.0.0/16"
        group_newbits  = 4
        subnet_newbits = 4
        group_stride   = 1
      }
      subnets = {
        dmz = { id = 2 }
      }
      machines = {
        web = {
          id         = 10
          os         = "linux"
          template   = "ubuntu"
          interfaces = [{ subnet = "dmz", host = 10 }]
        }
      }
    }
  }

  assert {
    condition     = output.networks["alpha/dmz"].cidr == "10.128.18.0/24" && output.networks["alpha/dmz"].router_ip == "10.128.18.1"
    error_message = "A custom address plan must drive the subnets"
  }
  assert {
    condition     = output.networks["alpha/transit"].cidr == "10.128.16.0/24"
    error_message = "A custom address plan must drive the transits"
  }
  assert {
    condition     = output.facts.border.trunk["alpha/transit"] == "10.128.16.254/24"
    error_message = "The border must hold the last usable host of the transit, whatever its size"
  }
  assert {
    condition     = output.vms["alpha/web"].nics[0].address == "10.128.18.10/24"
    error_message = "A machine must be addressed inside the custom plan"
  }
}

# lab prefix + group bits + subnet bits must leave room for the hosts
run "rejects_an_address_plan_that_does_not_fit" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { lab_range = "10.128.0.0/24" }
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# A subnet id must fit in the bits reserved for it
run "rejects_a_subnet_id_outside_the_address_plan" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { subnet_newbits = 4 }
      subnets                = { dmz = { id = 20 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# A DHCP range is a set of offsets from the network address: it must fit in the subnet the
# address plan gives, which a /24 used to guarantee
run "rejects_a_dhcp_range_outside_a_small_subnet" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { lab_range = "10.128.0.0/16", group_newbits = 4, subnet_newbits = 5, group_stride = 1 }
      subnets                = { dmz = { id = 1, dhcp = { start = 100, stop = 200 } } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# Same bound for a static host
run "rejects_a_machine_host_outside_a_small_subnet" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { lab_range = "10.128.0.0/16", group_newbits = 4, subnet_newbits = 5, group_stride = 1 }
      subnets                = { dmz = { id = 1 } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "dmz", host = 200 }] }
      }
    }
  }
  expect_failures = [var.lab]
}

# The VPN splits vpn_range twice by 8 bits
run "rejects_a_vpn_range_that_does_not_fit" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { vpn_range = "172.16.0.0/24" }
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# The VPN split belongs to the scenario too: a tighter plan packs the peers into a /20
run "the_scenario_owns_its_vpn_split" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { vpn_range = "172.16.0.0/20", vpn_group_newbits = 4, vpn_peer_newbits = 4 }
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }

  assert {
    condition     = output.facts.vpn.admin_subnet == "172.16.0.0/24"
    error_message = "Wrong admin subnet for a custom VPN split"
  }
  assert {
    condition     = output.facts.vpn.admin_addresses == ["172.16.0.32/28"]
    error_message = "Wrong admin address for a custom VPN split"
  }
  assert {
    condition     = output.facts.vpn.groups["bravo"].subnet == "172.16.2.0/24"
    error_message = "Wrong group subnet for a custom VPN split"
  }
  assert {
    condition     = output.facts.vpn.groups["bravo"].addresses == ["172.16.2.16/28", "172.16.2.32/28", "172.16.2.48/28"]
    error_message = "Wrong student addresses for a custom VPN split"
  }
}

# A group id must fit in the bits reserved for it inside vpn_range
run "rejects_a_group_id_outside_the_vpn_split" {
  command = plan
  variables {
    groups = { alpha = { id = 20, students = 1 } }
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys        = []
      addressing             = { vpn_group_newbits = 4 }
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# border.vpn.admin_count must fit in the peer space, the server excluded
run "rejects_too_many_vpn_admins_for_the_peer_split" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1", vpn = { admin_count = 3 } }
      ssh_public_keys        = []
      addressing             = { vpn_peer_newbits = 2 }
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# terraform test runs in the "default" workspace: bravo is left out, alpha is kept
run "a_group_is_restricted_to_its_workspaces" {
  command = apply

  variables {
    groups = {
      alpha = { id = 1, students = 2, workspaces = ["default"] }
      bravo = { id = 2, students = 3, workspaces = ["esxi1"] }
    }
  }

  assert {
    condition     = keys(output.networks) == ["alpha/dmz", "alpha/intra", "alpha/transit"]
    error_message = "Only the networks of the groups of this workspace must be planned"
  }
  assert {
    condition     = length(output.vms) == 3
    error_message = "Expected the border, the router and the machine of alpha alone"
  }
  # the id drives the addressing, so leaving a group out must not renumber the others
  assert {
    condition     = output.networks["alpha/dmz"].cidr == "10.10.20.0/24"
    error_message = "A group left out of the workspace must not shift the ranges of the others"
  }
  assert {
    condition     = keys(output.facts.vpn.groups) == ["alpha"]
    error_message = "The VPN profiles must follow the groups of the workspace"
  }
}

run "rejects_an_empty_workspaces_list" {
  command = plan

  variables {
    groups = {
      alpha = { id = 1, students = 2, workspaces = [] }
    }
  }

  expect_failures = [var.groups]
}

run "rejects_a_workspace_that_deploys_no_group" {
  command = plan

  variables {
    groups = {
      alpha = { id = 1, students = 2, workspaces = ["esxi1"] }
      bravo = { id = 2, students = 3, workspaces = ["esxi2"] }
    }
  }

  expect_failures = [var.groups]
}

# A lab may run without any VPN, as long as the border says who reaches it from the WAN
run "a_lab_can_run_without_a_vpn" {
  command = apply
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border = {
        wan_address         = "192.168.1.50/24"
        wan_gateway         = "192.168.1.1"
        wan_allowed_sources = ["192.168.1.10/32"]
        vpn                 = { enabled = false }
      }
      ssh_public_keys = []
      subnets         = { dmz = { id = 1 } }
      machines        = {}
    }
  }
  assert {
    condition     = output.facts.vpn.enabled == false
    error_message = "facts.vpn.enabled must say the lab has no VPN"
  }
  assert {
    condition     = output.facts.border.wan_allowed_sources == tolist(["192.168.1.10/32"])
    error_message = "The border must carry the WAN sources allowed into the lab"
  }
  # The rest of the lab does not depend on the VPN
  assert {
    condition     = output.facts.networks["alpha/dmz"].cidr == "10.10.1.0/24"
    error_message = "lab.border.vpn.enabled must not change the address plan"
  }
}

# The VPN is the only way in: without it, the WAN sources are mandatory
run "rejects_a_lab_without_a_vpn_and_without_wan_sources" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1", vpn = { enabled = false } }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

run "rejects_an_unknown_vpn_mode" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1", vpn = { mode = "per-group" } }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}

# A documented decision, not an oversight: one profile already reaches every subnet of its group
run "rejects_the_per_interface_vpn_mode" {
  command = plan
  variables {
    lab = {
      default_admin_user     = "admin-test"
      default_admin_password = "default-test"
      border                 = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1", vpn = { mode = "per_interface" } }
      ssh_public_keys        = []
      subnets                = { dmz = { id = 1 } }
      machines               = {}
    }
  }
  expect_failures = [var.lab]
}
