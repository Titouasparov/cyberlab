variable "vswitch_name" {
  type = string
}

# ESXi normalises this to 128 and reports it back, so any other value drifts for ever and every
# apply would replace the vSwitch, taking down every port group with it
variable "ports" {
  type    = number
  default = 128
}

variable "portgroups" {
  description = "Port group name => VLAN id"
  type        = map(number)
}

variable "trunk_portgroup" {
  type = string
}
