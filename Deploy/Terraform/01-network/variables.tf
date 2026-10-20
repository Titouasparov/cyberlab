variable "proxmox" {
  type = object({
    url       = string
    token_id  = string
    token     = string
    node_name     = string
    host = string
  })
  sensitive = true
}
variable "bridges" {
  type = map(object({
    address       = string
    vlan_aware    = bool
    snat          = bool
  }))
  default = {
  }
}

variable "zone_config" {
  type = object({
    type   = optional(string, "vlan")
    id     = optional(string, "vlabzone")
    ipam   = optional(string, "pve")
    bridge = optional(string, "vmbrlan")
  })
}

variable lab_bridge_name {type = string}

variable "vnets" {
  type = map(object({
    name       = string
    vlan_aware = optional(bool, false)
    tag        = optional(number)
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