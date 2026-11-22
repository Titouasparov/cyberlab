variable "vm_name" {
  description = "VM name"
  type        = string
}

variable "node_name" {
  description = "Target proxmox node"
  type        = string
}

variable "template_id" {
  description = "Template ID to clone"
  type        = number
}

variable "vm_id" {
  type    = number
  default = null
}

variable "cpu_cores" {
  description = "CPU cores"
  type        = number
  default     = 2
}

variable "memory" {
  description = "RAM"
  type        = number
  default     = 2048
}

variable "qemu_agent" {
  description = "Enable QEMU agent"
  type        = bool
  default     = true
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

variable "dns" {
  type    = list(string)
  default = ["1.1.1.1"]
}

variable "gateway" {
  description = "Gateway for the VM"
  type        = string
  default     = null
}

# --- Variables Cloud-Init (Optionnel mais recommandé pour Linux) ---

variable "admin_user" {
  type    = string
  default = "ubuntu"
}

variable "admin_password" {
  type      = string
  sensitive = true
  default   = null
}

variable "ssh_keys" {
  type    = list(string)
  default = []
}

variable "user_data_path" {
  description = "Path to a user-data file, .tftpl accepted, as the caller resolves it (path.module)"
  type        = string
  default     = null
}

variable "network_data_path" {
  description = "Path to a network-data file, .tftpl accepted, as the caller resolves it (path.module)"
  type        = string
  default     = null
}

variable "template_vars" {
  description = "Additional variables to pass to the templatefile function for user-data and network-data"
  type        = any
  default     = {}
}

variable "snippets_datastore" {
  description = "Datastore for the snippets (user-data and network-data)"
  type        = string
  default     = "local"
}

variable "cloud_init_datastore" {
  description = "Datastore for the cloud-init drive"
  type        = string
  default     = "local-lvm"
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
