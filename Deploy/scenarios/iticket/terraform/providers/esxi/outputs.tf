output "lab" {
  description = "Input of cyberlab inventory"
  value       = module.lab.facts
}

# terraform output -json vmx | python3 ../../../../common/Terraform/scripts/gen_vmx.py ...
output "vmx" {
  description = "Per VM: template and vmx lines, input of common/Terraform/scripts/gen_vmx.py"
  sensitive   = true
  value       = module.lab.vmx
}
