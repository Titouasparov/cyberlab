variable "wan_network" {
  type    = string
  default = "VM Network"
}

variable "trunk_portgroup" {
  type    = string
  default = "jetparts-trunk"
}

variable "border_wan" {
  type = map(object({
    address = string
    gateway = string
  }))
  default = {}
}

variable "templates" {
  type = map(string)
}
