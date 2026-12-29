# Offline generator of the vmx/lab outputs: no provider block, so Terraform never connects to an ESXi.
# The esxi/lab module can't be reused here: it contains the network module (esxi_* resources), whose
# required_providers pulls in the esxi provider and makes josenk connect even when disabled. So this
# root wires the pure topology module and the esxi/vm module directly (vm clones over an SSH
# provisioner, not an esxi_* resource), exactly as esxi/lab wires them, minus network. Read the
# outputs from a plan; never apply (apply would try the SSH clone):
#   TF_WORKSPACE=esxi1 terraform plan -out=plan.bin
#   terraform show -json plan.bin | jq '.output_changes.vmx.after' > vmx.json
#   ../../../../common/Terraform/scripts/esxi/gen_vmx.py vmx.json out/
# The lab facts come out the same way: jq '.output_changes.lab.after'. Keep in step with esxi/lab/main.tf.
locals {
  groups = jsondecode(file("${path.root}/../../../groups.json"))
  lab    = jsondecode(file("${path.root}/../../../lab.json"))
  network_names = merge(
    { wan = var.wan_network, trunk = var.trunk_portgroup },
    { for key, network in module.topology.networks : key => network.portgroup },
  )
}

module "topology" {
  source      = "../../../../common/Terraform/modules/topology"
  lab         = local.lab
  groups      = local.groups
  name_prefix = "jetparts"
  border_wan  = lookup(var.border_wan, terraform.workspace, null)
}

module "vm" {
  source   = "../../../../common/Terraform/modules/esxi/vm"
  for_each = module.topology.vms

  # Never reached: this root is only ever planned, never applied
  esxi_host    = ""
  ssh_password = ""
  datastore    = ""
  template     = var.templates[each.value.template]

  name     = each.value.name
  hostname = each.value.hostname
  os       = each.value.os
  cpus     = each.value.cpus
  memory   = each.value.memory
  gateway  = each.value.gateway
  dns      = module.topology.facts.dns
  nics = [
    for nic in each.value.nics : {
      network = local.network_names[nic.network]
      address = nic.address
      dhcp    = nic.dhcp
      mac     = nic.mac
    }
  ]
  commands       = each.value.commands
  admin_user     = each.value.admin_user
  admin_password = each.value.admin_password
  ssh_keys       = local.lab.ssh_public_keys
}

output "lab" {
  description = "Input of cyberlab inventory (same as providers/esxi output lab)"
  value       = module.topology.facts
}

output "vmx" {
  description = "Per VM name: template and vmx lines, input of Terraform/scripts/esxi/gen_vmx.py"
  sensitive   = true
  value       = { for vm in module.vm : vm.vmx.name => vm.vmx }
}
