variable "proxmox" {
  type = object({
    url       = string
    node_name = string
    user      = string
    password  = string
  })
  sensitive = true
}

variable "templates" {
  description = "Template key used in lab.json => Proxmox template id"
  type        = map(number)
}

variable "border_wan_address" {
  description = "Replaces border.wan_address of lab.json on this hypervisor"
  type        = string
  default     = null
}
