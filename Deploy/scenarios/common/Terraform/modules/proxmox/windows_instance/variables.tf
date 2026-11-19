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

variable "nics" {
  description = "NICs in order, hardware and IP configuration of each one. address: CIDR, \"dhcp\", or null to leave the NIC out of the cloud-init IP configuration"
  type = list(object({
    bridge      = string
    vlan_tag    = optional(number)
    model       = optional(string, "virtio")
    mac_address = optional(string)
    address     = optional(string)
  }))

  # The ip_config blocks are positional: the n-th block configures the n-th NIC
  validation {
    condition = alltrue([
      for index, nic in var.nics : nic.address != null || alltrue([for later in slice(var.nics, index, length(var.nics)) : later.address == null])
    ])
    error_message = "The NICs without address must come after the NICs with one."
  }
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

variable "wait_for_ip" {
  type    = bool
  default = true
}

variable "hostname" {
  description = "Name the guest gives itself; defaults to the VM name of the hypervisor"
  type        = string
  default     = null
}
