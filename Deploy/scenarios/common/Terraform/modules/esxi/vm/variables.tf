variable "esxi_host" {
  type = string
}

variable "ssh_user" {
  type    = string
  default = "root"
}

variable "ssh_password" {
  description = "Used for SSH when the ESXi accepts no key"
  type        = string
  sensitive   = true
}

variable "datastore" {
  type = string
}

variable "template" {
  description = "Name of the powered off VM to clone"
  type        = string
}

variable "name" {
  description = "VM name"
  type        = string
}

variable "hostname" {
  type = string
}

variable "os" {
  type = string

  validation {
    condition     = contains(["vyos", "linux", "windows"], var.os)
    error_message = "os must be vyos, linux or windows."
  }
}

variable "firmware" {
  type        = string
  default     = "efi"
  description = "Firmware of the clone. Must match the imported template (module esxi/template)"

  validation {
    condition     = contains(["efi", "bios"], var.firmware)
    error_message = "firmware must be efi or bios."
  }
}

variable "cpus" {
  type = number
}

variable "memory" {
  type = number
}

variable "nics" {
  description = "NICs in order. network is the port group name, address the IP in CIDR notation if any, dhcp to let the OS use DHCP, mac the fixed MAC"
  type = list(object({
    network = string
    address = optional(string)
    dhcp    = optional(bool, false)
    mac     = optional(string)
  }))

  # Every NIC is pinned to its MAC: netplan and VyOS find their interfaces by it, and the DHCP server
  # reserves the addresses on it
  validation {
    condition     = alltrue([for nic in var.nics : nic.mac != null])
    error_message = "Every NIC needs a mac."
  }
}

variable "nic_type" {
  type    = string
  default = "vmxnet3"
}

variable "gateway" {
  type = string
}

variable "dns" {
  type    = list(string)
  default = ["1.1.1.1"]
}

variable "commands" {
  description = "VyOS configuration commands"
  type        = list(string)
  default     = []
}

variable "admin_user" {
  type = string
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "ssh_keys" {
  type    = list(string)
  default = []
}
