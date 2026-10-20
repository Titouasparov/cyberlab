variable "proxmox" {
  type = object({
    url       = string
    token_id  = string
    token     = string
    node_name     = string
  })
  sensitive = true
}

variable "windowsVMs" {
  description = "Dictionnaire des VMs Windows à déployer"
  type = map(object({
    vm_id      = optional(number)
    vm_name    = string
    ip_address = optional(string)
    bridge = string
    vlan_tag = string
    scripts_to_run     = optional(list(string))
    template_id = number
  }))
  default = {
    "dc" = {
      vm_name    = "windowsVM"
    }
  }
}