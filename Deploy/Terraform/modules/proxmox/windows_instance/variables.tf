variable "node_name" {
  description = "Node name"
  type        = string
  default     = "proxmox"
}

variable "vm_id" {
  description = "VM id"
  type        = number
  default     = null
}

variable "vm_name" {
  description = "VM name"
  type        = string
}

variable "template_id" {
  description = "Template id to clone"
  type        = number
}

variable "ip_address" {
  description = "IP address to assign to the VM"
  type        = string
  default     = "dhcp"
}

variable "cpu_cores" {
  type    = number
  default = 2
}

variable "memory" {
  type    = number
  default = 4096
}

variable "dns" {
  type    = list(string)
  default = ["1.1.1.1"]
}

variable "gateway" {
  description = "Gateway for the VM"
  type        = string
  default     = null
}

variable "network_interfaces" {
  type = map(object({
    bridge      = string
    vlan_tag    = optional(number)
    model       = optional(string, "virtio")
    mac_address = optional(string)
  }))
  default = {}
}

variable "cloud_init_datastore" {
  description = "Cloud init datastore"
  type        = string
  default     = "super_data"
}

variable "data_store" {
  description = "datastore"
  type        = string
  default     = "local"
}

variable "snippets_datastore" {
  description = "Snippets datastore"
  type        = string
  default     = "local"
}

variable "user_data_file_id" {
  description = "user-data file id"
  type        = string
  default     = null
}

variable "admin_username" {
  description = "Admin's name"
  type        = string
  default     = "Administrator"
}

variable "admin_password" {
  description = "Admin's password"
  type        = string
  sensitive   = true
}


# variable "setup_script" {
#   description = "setup_script"
#   type = string
#   default = null
# }


variable "scripts_to_run" {
  description = "Script list to run"
  type        = list(string)
  default     = []
}