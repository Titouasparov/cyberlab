# Body of the Proxmox VM root: every VM of the lab, sorted by guest family. The scenario is the
# directory holding lab.json and groups.json, passed as scenario_dir; the root keeps only the
# provider configuration, which no module can own.
terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

locals {
  lab = jsondecode(file("${var.scenario_dir}/lab.json"))

  network_names = merge(
    { wan = var.wan_bridge, trunk = var.lab_bridge },
    { for key, network in module.topology.networks : key => network.vnet },
  )

  # One entry per NIC, in order: bridge and IP configuration, for the Proxmox modules
  nics = {
    for key, vm in module.topology.vms : key => [
      for index, nic in vm.nics : {
        bridge = local.network_names[nic.network]
        # Pinned on every NIC, like on ESXi: VyOS pins its interface names to it (hw-id), the DHCP
        # server reserves the addresses on it, and the facts then describe what the VMs really use
        mac_address = nic.mac
        # VyOS: its commands set the addresses, only its first NIC stays on DHCP for cloud-init
        address = vm.os == "vyos" ? (index == 0 ? "dhcp" : null) : (nic.dhcp ? "dhcp" : nic.address)
      }
    ]
  }

  vyos_vms    = { for key, vm in module.topology.vms : key => vm if vm.os == "vyos" }
  linux_vms   = { for key, vm in module.topology.vms : key => vm if vm.os == "linux" }
  windows_vms = { for key, vm in module.topology.vms : key => vm if vm.os == "windows" }
}

module "topology" {
  source = "../../topology"

  lab        = local.lab
  groups     = jsondecode(file("${var.scenario_dir}/groups.json"))
  border_wan = var.border_wan
}

check "border_wan_in_lab_json" {
  assert {
    condition     = !can(local.lab.border.wan_address) && !can(local.lab.border.wan_gateway)
    error_message = "lab.json border.wan_address / wan_gateway are no longer read: set border_wan in the tfvars of the root."
  }
}

module "vyos" {
  source   = "../linux_instance"
  for_each = local.vyos_vms

  node_name   = var.proxmox.node_name
  vm_name     = each.value.name
  hostname    = each.value.hostname
  vm_id       = each.value.vm_id
  template_id = var.templates[each.value.template]
  cpu_cores   = each.value.cpus
  memory      = each.value.memory
  qemu_agent  = false

  nics = local.nics[each.key]

  # The addresses are set by the VyOS commands
  user_data_path = "${path.module}/../../../cloud-init/vyos-user-data.yaml.tftpl"
  template_vars  = { commands = each.value.commands }

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}

module "linux" {
  source   = "../linux_instance"
  for_each = local.linux_vms

  node_name   = var.proxmox.node_name
  vm_name     = each.value.name
  hostname    = each.value.hostname
  vm_id       = each.value.vm_id
  template_id = var.templates[each.value.template]
  cpu_cores   = each.value.cpus
  memory      = each.value.memory

  nics    = local.nics[each.key]
  gateway = each.value.gateway
  dns     = local.lab.dns

  wait_for_ip = !anytrue([for nic in each.value.nics : nic.dhcp])

  # The same cloud-config as on ESXi, so the admin account and the neutralising of the `ubuntu`
  # account of the template are described once for both hypervisors. linux_instance already feeds
  # it hostname, admin_user, admin_password and ssh_keys from the arguments below
  user_data_path = "${path.module}/../../../cloud-init/linux-user-data.yaml.tftpl"

  admin_user     = each.value.admin_user
  admin_password = each.value.admin_password
  ssh_keys       = local.lab.ssh_public_keys

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}

module "windows" {
  source   = "../windows_instance"
  for_each = local.windows_vms

  node_name      = var.proxmox.node_name
  vm_name        = each.value.name
  hostname       = each.value.hostname
  vm_id          = each.value.vm_id
  template_id    = var.templates[each.value.template]
  cpu_cores      = each.value.cpus
  memory         = each.value.memory
  scripts_to_run = ["init_network.ps1"]

  nics    = local.nics[each.key]
  gateway = each.value.nics[0].dhcp ? null : each.value.gateway
  dns     = local.lab.dns

  admin_username = each.value.admin_user
  admin_password = each.value.admin_password

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}
