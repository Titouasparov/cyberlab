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

variable "border_wan" {
  description = "Static WAN of the border: address (CIDR) and gateway. null: DHCP"
  type = object({
    address = string
    gateway = string
  })
  default = null
}
