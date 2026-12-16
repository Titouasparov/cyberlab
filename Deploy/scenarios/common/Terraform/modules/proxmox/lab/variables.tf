variable "scenario_dir" {
  description = "Directory of the scenario, the one holding lab.json and groups.json"
  type        = string
}

variable "proxmox" {
  type = object({
    url       = string
    node_name = string
    user      = string
    password  = string
  })
  sensitive = true
}

variable "templates" {
  description = "Template key used in lab.json => Proxmox template id"
  type        = map(number)
}

variable "border_wan" {
  description = "Static WAN of the border: address (CIDR) and gateway. null: DHCP"
  type = object({
    address = string
    gateway = string
  })
  default = null
}

variable "wan_bridge" {
  description = "Existing bridge, for the border WAN"
  type        = string
  default     = "vmbr0"
}

# Must match the lab_bridge of the proxmox/lab_network module, the stack that creates it
variable "lab_bridge" {
  type    = string
  default = "vmbrcyb"
}

variable "snippets_datastore" {
  type    = string
  default = "local"
}

variable "cloud_init_datastore" {
  type    = string
  default = "local-lvm"
}
