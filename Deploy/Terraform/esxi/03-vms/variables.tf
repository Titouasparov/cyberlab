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

variable "datastore" {
  type = string
}

variable "templates" {
  description = "Template key used in lab.json => VM name on the ESXi"
  type        = map(string)
}

variable "wan_network" {
  description = "Port group of the existing switch, for the border WAN"
  type        = string
  default     = "VM Network"
}

variable "trunk_portgroup" {
  type    = string
  default = "lab-trunk"
}
