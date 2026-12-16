variable "name_prefix" {
  description = "Scenario name, used to namespace shared VMs (the border) when several scenarios run on one ESXi. Empty keeps the legacy \"border\" name (e.g. proxmox callers)"
  type        = string
  default     = ""
}

variable "groups" {
  description = "Student groups (groups.json). The id is fixed so that removing a group never renumbers the others"
  type = map(object({
    id       = number
    students = number
    # Workspaces where the group is deployed, one per hypervisor. Absent = every workspace
    workspaces = optional(list(string))
  }))

  validation {
    condition     = alltrue([for name, group in var.groups : can(regex("^[a-z][a-z0-9]{0,15}$", name))])
    error_message = "Group names must match ^[a-z][a-z0-9]{0,15}$ (they end up in VM and port group names)."
  }

  # the group range is cidrsubnet(lab_range, group_newbits, id * group_stride), checked against
  # the address plan by var.lab: this variable cannot see var.lab without a validation cycle
  validation {
    condition     = alltrue([for group in var.groups : group.id >= 1 && floor(group.id) == group.id])
    error_message = "Group ids must be positive integers."
  }

  validation {
    condition     = length(distinct([for group in var.groups : group.id])) == length(var.groups)
    error_message = "Group ids must be unique."
  }

  # the upper bound is the VPN address plan, checked by var.lab
  validation {
    condition     = alltrue([for group in var.groups : group.students >= 1 && floor(group.students) == group.students])
    error_message = "A group must have at least 1 student, as a whole number."
  }

  # An empty list would deploy the group nowhere, in silence
  validation {
    condition     = alltrue([for group in var.groups : group.workspaces == null || length(group.workspaces) > 0])
    error_message = "A group workspaces list must name at least one workspace; remove the attribute to deploy the group everywhere."
  }

  # Catches a misspelled workspace name, which would otherwise plan an empty lab
  validation {
    condition = length([
      for group in var.groups : group
      if group.workspaces == null || contains(group.workspaces, terraform.workspace)
    ]) > 0
    error_message = "No group is deployed in this workspace: check the workspaces of groups.json against the workspace names of the root."
  }
}

variable "border_wan" {
  description = "Static WAN of the border: address (CIDR) and gateway. null: DHCP"
  type = object({
    address = string
    gateway = string
  })
  default = null
}

variable "lab" {
  description = "Lab definition, identical for each group (lab.json)"
  type = object({
    default_admin_user     = string
    default_admin_password = string
    # false: no router per group, the border holds .1 of the subnet and serves its DHCP
    subrouter = optional(bool, true)
    # Address plan. The defaults give 10.<group id * 10>.<subnet id>.0/24
    addressing = optional(object({
      lab_range = optional(string, "10.0.0.0/8")
      vpn_range = optional(string, "172.16.0.0/16")
      # bits taken from lab_range for the group, then from the group range for the subnet
      group_newbits  = optional(number, 8)
      subnet_newbits = optional(number, 8)
      # bits taken from vpn_range for the group, then from the group subnet for each peer
      vpn_group_newbits = optional(number, 8)
      vpn_peer_newbits  = optional(number, 8)
      # group range = cidrsubnet(lab_range, group_newbits, group.id * group_stride):
      # a stride of 10 keeps the group id readable in the address
      group_stride = optional(number, 10)
    }), {})
    border = object({
      # Who reaches the lab from the WAN. Empty: nothing comes in, the VPN is the only way
      wan_allowed_sources = optional(list(string), [])
      cpus                = optional(number, 2)
      memory              = optional(number, 2048)
      vpn = optional(object({
        enabled     = optional(bool, true)
        admin_count = optional(number, 1)
      }), {})
    })
    router = optional(object({
      cpus   = optional(number, 2)
      memory = optional(number, 2048)
      # Subnets the students of the group reach through the VPN. The others are admin-only
      students_can_reach = optional(list(string), [])
      # Allowed flows between the subnets of the group. Everything else is dropped
      allowed_flows = optional(list(object({
        from = string
        to   = string
      })), [])
    }), {})
    dns             = optional(list(string), ["1.1.1.1"])
    ssh_public_keys = list(string)
    subnets = map(object({
      id = number
      dhcp = optional(object({
        start = number
        stop  = number
      }))
      management      = optional(bool, false)
      only_for_groups = optional(list(string))
    }))
    machines = map(object({
      id       = number
      os       = string
      template = string
      role     = optional(string)
      # Number of identical instances of this machine in each group. With count > 1 the instances
      # are named <name>01 .. <name>NN and take the ids and the static hosts that follow the first one
      count = optional(number, 1)
      # Replace default_admin_user / default_admin_password of the lab on this machine, in every group
      admin_user     = optional(string)
      admin_password = optional(string)
      cpus           = optional(number, 2)
      memory         = optional(number, 2048)
      # host only: static address. dhcp only: lease from the router range.
      # Both: the OS uses DHCP and the router always hands out this host (reservation on the MAC)
      interfaces = list(object({
        subnet = string
        host   = optional(number)
        dhcp   = optional(bool, false)
      }))
      only_for_groups = optional(list(string))
    }))
  })

  validation {
    condition     = alltrue([for machine in var.lab.machines : machine.count >= 1 && floor(machine.count) == machine.count])
    error_message = "A machine count must be a positive integer."
  }

  # A machine with count = N reserves the ids id .. id + N - 1: the next machine must start after them
  validation {
    condition = (
      length(distinct(flatten([for machine in var.lab.machines : [for index in range(machine.count) : machine.id + index]])))
      == (length(var.lab.machines) == 0 ? 0 : sum([for machine in var.lab.machines : machine.count]))
    )
    error_message = "Machine ids must be unique once count is expanded: a machine with count = N reserves the ids id .. id + N - 1."
  }


  # The subnets must stay addressable: lab prefix + group bits + subnet bits, and room for the hosts
  validation {
    condition = (
      tonumber(split("/", var.lab.addressing.lab_range)[1])
      + var.lab.addressing.group_newbits + var.lab.addressing.subnet_newbits
    ) <= 30
    error_message = "addressing.lab_range is too small for group_newbits + subnet_newbits."
  }

  validation {
    condition     = alltrue([for subnet in var.lab.subnets : subnet.id < pow(2, var.lab.addressing.subnet_newbits)])
    error_message = "A subnet id must fit in addressing.subnet_newbits bits."
  }

  validation {
    condition     = alltrue([for group in var.groups : group.id * var.lab.addressing.group_stride < pow(2, var.lab.addressing.group_newbits)])
    error_message = "A group id, times addressing.group_stride, must fit in addressing.group_newbits bits."
  }

  validation {
    condition = alltrue([
      for name in concat(var.lab.router.students_can_reach, flatten([for flow in var.lab.router.allowed_flows : [flow.from, flow.to]])) :
      contains(keys(var.lab.subnets), name)
    ])
    error_message = "The router block references a subnet that is not defined in subnets."
  }

  # Inside the zone of a flat group VyOS lets the traffic through, so these rules would be written
  # nowhere: a group router is the only thing that applies them
  validation {
    condition     = var.lab.subrouter || (length(var.lab.router.students_can_reach) == 0 && length(var.lab.router.allowed_flows) == 0)
    error_message = "students_can_reach and allowed_flows need subrouter = true: the subnets of a flat group all see each other, and the students reach them all."
  }

  validation {
    condition     = var.lab.subrouter || alltrue([for subnet in var.lab.subnets : !subnet.management])
    error_message = "A management subnet needs subrouter = true: its flows are opened on the group router."
  }

  # A VPN peer is a /32, so the whole range may be used
  validation {
    condition = (
      tonumber(split("/", var.lab.addressing.vpn_range)[1])
      + var.lab.addressing.vpn_group_newbits + var.lab.addressing.vpn_peer_newbits
    ) <= 32
    error_message = "addressing.vpn_range is too small for vpn_group_newbits + vpn_peer_newbits."
  }

  validation {
    condition     = alltrue([for group in var.groups : group.id < pow(2, var.lab.addressing.vpn_group_newbits)])
    error_message = "A group id must fit in addressing.vpn_group_newbits bits."
  }

  # the students take the peer indexes 1 to students
  validation {
    condition     = alltrue([for group in var.groups : group.students < pow(2, var.lab.addressing.vpn_peer_newbits)])
    error_message = "The students of a group must fit in addressing.vpn_peer_newbits bits."
  }

  # 172.16.0.1 is the server, and the admins start at the peer index 2
  validation {
    condition = (
      var.lab.border.vpn.admin_count >= 1
      && floor(var.lab.border.vpn.admin_count) == var.lab.border.vpn.admin_count
      && var.lab.border.vpn.admin_count <= pow(2, var.lab.addressing.vpn_peer_newbits) - 2
    )
    error_message = "border.vpn.admin_count must be a positive integer, the server excluded, that fits in addressing.vpn_peer_newbits bits."
  }

  # Without a VPN nothing reaches the machines unless the border lets the WAN in, Ansible included
  validation {
    condition     = var.lab.border.vpn.enabled || length(var.lab.border.wan_allowed_sources) > 0
    error_message = "Without border.vpn.enabled, border.wan_allowed_sources must say who reaches the lab."
  }


  # A VyOS router has one NIC for the transit network and one per subnet, and a VM is limited to 10 NICs
  validation {
    condition     = length(var.lab.subnets) >= 1 && length(var.lab.subnets) <= 9
    error_message = "A lab must have between 1 and 9 subnets."
  }

  # 0 is the transit network, and the VLAN is <group id * 100> + <subnet id>
  validation {
    condition     = alltrue([for subnet in var.lab.subnets : subnet.id >= 1 && subnet.id <= 99])
    error_message = "Subnet ids must be between 1 and 99."
  }

  validation {
    condition     = length(distinct([for subnet in var.lab.subnets : subnet.id])) == length(var.lab.subnets)
    error_message = "Subnet ids must be unique."
  }

  # 0 is the border and 1 the router of each group
  validation {
    condition     = alltrue([for machine in var.lab.machines : machine.id >= 2 && machine.id <= 99])
    error_message = "Machine ids must be between 2 and 99."
  }

  validation {
    condition     = length(distinct([for machine in var.lab.machines : machine.id])) == length(var.lab.machines)
    error_message = "Machine ids must be unique."
  }

  validation {
    condition     = alltrue([for machine in var.lab.machines : contains(["linux", "windows"], machine.os)])
    error_message = "Machine os must be linux or windows."
  }

  validation {
    condition     = alltrue([for machine in var.lab.machines : length(machine.interfaces) >= 1 && length(machine.interfaces) <= 10])
    error_message = "A machine must have between 1 and 10 interfaces."
  }

  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [for nic in machine.interfaces : contains(keys(var.lab.subnets), nic.subnet)]
    ]))
    error_message = "A machine interface references a subnet that is not defined in subnets."
  }

  # A machine is only deployed in the groups that have all its subnets. An unknown subnet is left to
  # the validation above.
  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [
        for nic in machine.interfaces : (
          try(var.lab.subnets[nic.subnet].only_for_groups, null) == null ? true :
          machine.only_for_groups == null ? false :
          length(setsubtract(machine.only_for_groups, var.lab.subnets[nic.subnet].only_for_groups)) == 0
        )
      ]
    ]))
    error_message = "A machine is deployed in a group that does not have one of its subnets: its only_for_groups must be within the only_for_groups of each of its subnets."
  }

  # A misspelled group would silently leave the subnet or the machine out of every group
  validation {
    condition = alltrue([
      for name in flatten(concat(
        [for subnet in var.lab.subnets : coalesce(subnet.only_for_groups, [])],
        [for machine in var.lab.machines : coalesce(machine.only_for_groups, [])],
      )) : contains(keys(var.groups), name)
    ])
    error_message = "only_for_groups references a group that is not defined in groups."
  }

  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [for nic in machine.interfaces : nic.host != null || nic.dhcp]
    ]))
    error_message = "A machine interface needs a host, dhcp = true, or both."
  }

  # .1 is the router, and the broadcast is excluded: the bound follows the size of the subnet
  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [for nic in machine.interfaces :
        nic.host == null ? true : nic.host >= 2 && nic.host <= pow(2, 32 - (
          tonumber(split("/", var.lab.addressing.lab_range)[1])
          + var.lab.addressing.group_newbits + var.lab.addressing.subnet_newbits
        )) - 2
      ]
    ]))
    error_message = "A machine interface host must be between 2 and the last usable host of its subnet (.1 is the router, the broadcast is excluded)."
  }

  validation {
    condition = length(distinct(flatten([
      for machine in var.lab.machines : [for nic in machine.interfaces : "${nic.subnet}/${nic.host}" if nic.host != null]
      ]))) == length(flatten([
      for machine in var.lab.machines : [for nic in machine.interfaces : nic if nic.host != null]
    ]))
    error_message = "Two machine interfaces use the same address."
  }

  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [
        for nic in machine.interfaces : nic.dhcp ? try(var.lab.subnets[nic.subnet].dhcp, null) != null : true
      ]
    ]))
    error_message = "A machine interface uses dhcp on a subnet without a dhcp range."
  }

  # A static address or a reservation inside the range could also be leased to another machine
  validation {
    condition = alltrue(flatten([
      for machine in var.lab.machines : [
        for nic in machine.interfaces : (
          nic.host == null ? true :
          try(var.lab.subnets[nic.subnet].dhcp, null) == null ? true :
          nic.host < var.lab.subnets[nic.subnet].dhcp.start || nic.host > var.lab.subnets[nic.subnet].dhcp.stop
        )
      ]
    ]))
    error_message = "A machine interface host is inside the dhcp range of its subnet."
  }

  # A DHCP range is a set of offsets from the network address: it must fit in the subnet
  validation {
    condition = alltrue([
      for subnet in var.lab.subnets : subnet.dhcp == null ? true : (
        subnet.dhcp.start >= 2 && subnet.dhcp.start <= subnet.dhcp.stop
        && subnet.dhcp.stop <= pow(2, 32 - (
          tonumber(split("/", var.lab.addressing.lab_range)[1])
          + var.lab.addressing.group_newbits + var.lab.addressing.subnet_newbits
        )) - 2
      )
    ])
    error_message = "A DHCP range must start at 2 or more and stop at the last usable host of the subnet."
  }
}
