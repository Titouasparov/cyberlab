# Proxmox provider
variable "proxmox" {
  type = object({
    api_url   = string
    token_id  = string
    token     = string
    node_name = string
    user      = optional(string)
    host      = optional(string)
    password  = optional(string)
  })
  default = {
    api_url   = ""
    token_id  = ""
    token     = ""
    node_name = ""
  }
}


variable "target_storage" {
  type    = string
  default = null
}

variable "vm_id" {
  type    = number
  default = null
}

variable "os_iso_file" {
  type = string
}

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

# Vmware provider
variable "guest_os_type" {
  type    = string
  default = "debian12-64"
}

variable "hw_version" {
  type    = number
  default = 19
}

variable "headless" {
  type    = bool
  default = false
}


variable "static_prefix" { 
  type = number
  default = 24
}
variable "static_gateway" {
  type = string
  default = null  # ex: "192.168.5.2" (la passerelle NAT de vmnet8)
}
variable "static_dns" {
  type = list(string)
  default = ["1.1.1.1"]
}

# Shell scripts run on the guest before the cleaning, relative to this directory. This is how a
# specialised template is built from the same base: the var file of a template names the runtimes
# it bakes in, and nothing else changes. Ansible still checks and installs what it needs, so a
# machine deployed from the plain base works too -- only slower, and with the internet open
variable "provision_scripts" {
  type    = list(string)
  default = ["scripts/ubuntu/noop.sh"]
}

# Which template of its family this is. Its Proxmox id and its VMware build address follow from it,
# so a var file only says what the template is, never where the build machinery puts it
variable "template_index" {
  type    = number
  default = 0
}

# Output root (override with -var output_root=/path)
variable "output_root" {
  type    = string
  default = null
}

locals {
  output_dir = "${coalesce(var.output_root, "${path.root}/../output")}/${var.template_name}"
}
