variable "scenario_dir" {
  description = "Directory of the scenario, the one holding lab.json and groups.json"
  type        = string
}

variable "scenario" {
  description = "Short scenario name (airocorp, iticket, ...). Namespaces the border VM on a shared ESXi"
  type        = string
}

variable "esxi" {
  description = "The hypervisor to act on: the entry of esxi_hosts the root selected with its workspace"
  type = object({
    esxi_host = string
    username  = string
    password  = string
  })
  sensitive = true
}

variable "border_wan_addresses" {
  description = "Per workspace, replaces border.wan_address of lab.json. Needed when two hosts run the same scenario on one LAN"
  type        = map(string)
  default     = {}
}

variable "datastore" {
  type = string
}

variable "templates" {
  description = "Template key used in lab.json => name of the template VM on the ESXi (imported by the esxi/templates root)"
  type        = map(string)
}

variable "lab_vswitch" {
  type    = string
  default = "vSwitchLab"
}

variable "trunk_portgroup" {
  type    = string
  default = "lab-trunk"
}

variable "wan_network" {
  type    = string
  default = "VM Network"
}
