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
  type = number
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

variable "network_interfaces" {
  description = "Interface list"
  type = list(object({
    bridge  = string
    vlan_id = optional(number)
    model   = optional(string, "virtio")
  }))
  default = []
}

# --- Variables Cloud-Init (Optionnel mais recommandé pour Linux) ---

variable "admin_user" {
  description = "local Admin user"
  type        = string
  default     = "ubuntu"
}

variable "admin_password" {
  description = "Local admin's password"
  type        = string
  sensitive   = true
  default     = null
}

variable "ssh_keys" {
  description = "SSH keys list"
  type        = list(string)
  default     = []
}

variable "ip_address" {
    type = string
    default = null
}

variable "gateaway" {
    type = string
    default = null
}

variable "qemu_agent" {
  type = bool
  default = true
}

variable "user_data_file_id" {
  description = "cloud init user file"
  type        = string
  default     = null
}

variable "network_data_file_id" {
  type = string
  default = null
}