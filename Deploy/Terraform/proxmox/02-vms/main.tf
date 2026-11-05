terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

provider "proxmox" {
  endpoint = var.proxmox.url
  insecure = true
  username = var.proxmox.user
  password = var.proxmox.password
  ssh {
    agent    = true
    username = "root"
    password = var.proxmox.password
  }
}

module "topology" {
  source = "../../modules/topology"

  lab    = local.lab_with_wan
  groups = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/groups.json"))
}

locals {
  lab = jsondecode(file("${path.root}/../../../scenarios/${var.scenario}/lab.json"))

  # Two borders can share a LAN when the same lab also runs on ESXi
  lab_with_wan = merge(local.lab, {
    border = merge(local.lab.border, var.border_wan_address == null ? {} : { wan_address = var.border_wan_address })
  })

  network_names = merge(
    { wan = var.wan_bridge, trunk = var.lab_bridge },
    { for key, network in module.topology.networks : key => network.vnet },
  )

  # map keys keep the NIC order: nic0, nic1...
  network_interfaces = {
    for key, vm in module.topology.vms : key => {
      for index, nic in vm.nics : "nic${index}" => {
        bridge = local.network_names[nic.network]
      }
    }
  }

  vyos_vms    = { for key, vm in module.topology.vms : key => vm if vm.os == "vyos" }
  linux_vms   = { for key, vm in module.topology.vms : key => vm if vm.os == "linux" }
  windows_vms = { for key, vm in module.topology.vms : key => vm if vm.os == "windows" }
}

module "vyos" {
  source   = "../../modules/proxmox/linux_instance"
  for_each = local.vyos_vms

  node_name   = var.proxmox.node_name
  vm_name     = each.value.name
  vm_id       = each.value.vm_id
  template_id = var.templates[each.value.template]
  cpu_cores   = each.value.cpus
  memory      = each.value.memory
  qemu_agent  = false

  network_interfaces = local.network_interfaces[each.key]

  # The addresses are set by the VyOS commands
  user_data_path = "../../cloud-init/vyos-user-data.yaml.tftpl"
  template_vars  = { commands = each.value.commands }

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}

module "linux" {
  source   = "../../modules/proxmox/linux_instance"
  for_each = local.linux_vms

  node_name   = var.proxmox.node_name
  vm_name     = each.value.name
  vm_id       = each.value.vm_id
  template_id = var.templates[each.value.template]
  cpu_cores   = each.value.cpus
  memory      = each.value.memory

  nics              = each.value.nics
  gateway            = each.value.gateway
  dns                = local.lab.dns
  network_interfaces = local.network_interfaces[each.key]

  admin_user     = local.lab.default_admin_user
  admin_password = each.value.admin_password
  ssh_keys       = local.lab.ssh_public_keys

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}

module "windows" {
  source   = "../../modules/proxmox/windows_instance"
  for_each = local.windows_vms

  node_name      = var.proxmox.node_name
  vm_name        = each.value.name
  vm_id          = each.value.vm_id
  template_id    = var.templates[each.value.template]
  cpu_cores      = each.value.cpus
  memory         = each.value.memory
  scripts_to_run = ["init_network.ps1"]

  ip_address         = each.value.nics[0].address
  gateway            = each.value.gateway
  dns                = local.lab.dns
  network_interfaces = local.network_interfaces[each.key]

  admin_username = local.lab.default_admin_user
  admin_password = each.value.admin_password

  snippets_datastore   = var.snippets_datastore
  cloud_init_datastore = var.cloud_init_datastore
}
