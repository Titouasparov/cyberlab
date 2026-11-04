variable "vswitch_name" {
  type = string
}

variable "ports" {
  type    = number
  default = 1024
}

variable "portgroups" {
  description = "Port group name => VLAN id"
  type        = map(number)
}

variable "trunk_portgroup" {
  type = string
}
