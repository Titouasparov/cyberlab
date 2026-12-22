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

variable "border_wan" {
  description = "Per workspace: static WAN of the border (address in CIDR, gateway). A workspace left out takes its WAN from DHCP"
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
  description = "Template key used in lab.json => name of the template VM on the ESXi (imported by the esxi/templates root)"
  type        = map(string)
}

variable "create_network" {
  description = "Let Terraform create the vSwitch and port groups. Set false when they already exist on the ESXi and must not be managed: the VMs still clone over SSH and attach to the existing port groups by name."
  type        = bool
  default     = true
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
