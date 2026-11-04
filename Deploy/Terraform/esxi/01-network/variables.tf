variable "esxi" {
  type = object({
    esxi_host = string
    username  = string
    password  = string
  })
  sensitive = true
}

variable "lab_vswitch" {
  type    = string
  default = "vSwitchLab"
}

variable "trunk_portgroup" {
  type    = string
  default = "lab-trunk"
}
