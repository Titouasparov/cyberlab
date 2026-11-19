variable "esxi_hosts" {
  description = "One hypervisor per Terraform workspace; the key is the workspace name"
  type = map(object({
    esxi_host = string
    username  = string
    password  = string
  }))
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
  description = "Template key used in lab.json => name of the VM imported on the ESXi"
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
