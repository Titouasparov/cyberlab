variable "zone_id" { type = string }
variable "node_name" { type = string }
variable "name" { type = string }
variable "host_untagged_address" {
  type    = string
  default = null
}

variable "subnets" {
  type = map(object({
    address    = string
    gateway = optional(string)
    snat       = optional(bool, false)
    dhcp_range = optional(object({
      start_address = string
      end_address   = string
    }), null)
  }))
}

variable "host_vlans" {
  type = list(object({
    vlan_id = number
    address = string
    comment = optional(string, "")
  }))
  default = []
}

variable "vlan_aware" {
  type    = bool
  default = false
}