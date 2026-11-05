variable "scenario" {
  description = "Folder in Deploy/scenarios holding lab.json and groups.json"
  type        = string
}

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
