variables {
  groups = {
    alpha = { id = 1, students = 2 }
    bravo = { id = 2, students = 3 }
  }
  lab = {
    border          = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
    ssh_public_keys = ["ssh-ed25519 AAAATEST cle-test"]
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
      border          = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys = ["ssh-ed25519 AAAATEST cle-test"]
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
      border          = { wan_address = "192.168.1.50/24", wan_gateway = "192.168.1.1" }
      ssh_public_keys = []
      subnets         = { dmz = { id = 20 } }
      machines = {
        web = { id = 10, os = "linux", template = "ubuntu", interfaces = [{ subnet = "nope", host = 10 }] }
      }
    }
  }
  expect_failures = [var.lab]
}
