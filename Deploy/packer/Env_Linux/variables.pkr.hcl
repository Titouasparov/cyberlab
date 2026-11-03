# Proxmox provider
variable "proxmox" {
  type = object({
    api_url       = string
    token_id      = string
    token         = string
    node_name     = string
    user          = optional(string)
    host          = optional(string)
    password      = optional(string)
  })
} 


variable "target_storage"  {type = string}
variable "vm_id" {type = number}
variable os_iso_file { type = string }

variable "network_adapters" {
  type = map(object({
    bridge      = string
    model       = optional(string, "virtio")
    vlan_tag    = optional(number)
    mac_address = optional(string)
    firewall    = optional(bool, false)
  }))
}

variable "http_directory" {
  type = string
  default = null
}

variable "bios" {
  type = string
  default = "ovmf"
}

# OS and hardware specs

variable "cores"{
  type = number
  default = 2
}
variable "memory"{
  type = number
  default = 4096
}
variable "disk_size"{
  type = string
  default = "20G"
}
variable "provisioning_scripts" { 
  type = list(string) 
  default=null
}

variable "template_name" {type = string}


variable "communicator"{
  type = string
  default = "ssh"
}
variable "qemu" {
  type = bool
  default = true
}

variable "ssh_host"{
  type = string
  default = null
}

variable "ssh_username"{
  type = string
  default = "root"
}

variable "ssh_password"{
  type = string
  default = "packer456"
}

variable "boot_commands"{
  type = list(string)
  default = []
}

variable "gateaway" {
  type = string
  default = ""
}

variable "cloud_init" {
  type = bool
  default = false
}

variable "use_cloud_init" {
  type = bool
  default = false
}

variable "boot_wait" {
  type = string
  default = "20s"
}

variable "bastion" {
  type = bool
  default = false
}

variable "target_provider" {
  type    = string
}

# Vmware provider
variable "iso_url"       { type = string, default = null }
variable "iso_checksum"  { type = string, default = "none" }
variable "guest_os_type" { type = string, default = "debian12-64" }
variable "hw_version"    { type = number, default = 17 }
variable "build_network" { type = string, default = "nat" }
variable "headless"      { type = bool,   default = false }