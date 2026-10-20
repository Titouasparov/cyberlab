variable "proxmox" {
  type = object({
    url       = string
    token_id  = string
    token     = string
    node_name     = string
  })
  sensitive = true
}

variable "vnets" {
  type = map(object({
    name       = string
    vlan_aware = optional(bool, false)
    host_untagged_address = optional(string,null)
    subnets = map(object({
      address = string
      gateway = optional(string)
      snat    = optional(bool, true)
      dhcp_range = optional(object({
        start_address = string
        end_address   = string
      }), null)
    }))
    host_vlans = optional(list(object({
      vlan_id = number
      address = string
      comment = optional(string, "")
    })), [])
  }))
}

variable "username" {
  type = string
  default = ""
}

variable "password" {
  type = string
  default = ""
}

variable "host" {
  type = string
  default = ""
}