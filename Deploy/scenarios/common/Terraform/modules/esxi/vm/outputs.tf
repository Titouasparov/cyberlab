output "vmx" {
  description = "Template to clone and the vmx lines to set on it: input of Terraform/scripts/gen_vmx.py"
  sensitive   = true
  value = {
    name     = var.name
    template = var.template
    settings = local.vmx
  }
}
