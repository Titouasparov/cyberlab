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

  # netplan finds the Linux NICs by MAC, and the router reserves the DHCP addresses on the MAC
  validation {
    condition     = alltrue([for nic in var.nics : (var.os != "windows" || nic.dhcp) ? nic.mac != null : true])
    error_message = "A NIC of a Linux or VyOS VM, or a NIC using dhcp, needs a mac."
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
