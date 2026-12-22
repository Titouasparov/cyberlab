variable "esxi_hosts" {
  description = "One hypervisor per Terraform workspace; the key is the workspace name"
  type = map(object({
    esxi_host = string
    username  = string
    password  = string
  }))
  sensitive = true
}

variable "border_wan" {
  description = "Per workspace: static WAN of the border. A workspace left out takes its WAN from DHCP"
  type = map(object({
    address = string
    gateway = string
  }))
  default = {}
}

variable "datastore" {
  type = string
}

variable "templates" {
  description = "Template key used in lab.json => name of the VM imported on the ESXi"
  type        = map(string)
}

variable "wan_network" {
  type    = string
  default = "VM Network"
}

variable "create_network" {
  description = "Let Terraform create the vSwitch and port groups. Set false when they already exist on the ESXi and must stay out of the state."
  type        = bool
  default     = true
}
