output "lab" {
  description = "Input of cyberlab inventory"
  value = merge(module.topology.facts, {
    # By Ansible group
    credentials = {
      lab_linux   = { ansible_user = var.linux_admin_user, ansible_password = local.lab.admin_password }
      lab_windows = { ansible_user = var.windows_admin_user, ansible_password = local.lab.admin_password }
    }
  })
}
