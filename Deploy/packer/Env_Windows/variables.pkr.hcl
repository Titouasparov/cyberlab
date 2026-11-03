variable "proxmox" {
  type = object({
    api_url       = string
    token_id      = string
    token         = string
    node_name     = string
    user          = string
  })
  sensitive = true
} 

variable "target_storage"  {type = string}

variable "admin_password" {
  type      = string
  sensitive = true
}
variable "vm_id" {
  type = string
}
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
  default = "60G"
}
variable "os_iso_file" { type = string }

variable "provisioning_scripts" { 
  type = list(string) 
  default=null
  }
variable "cloud_init_conf" { type = string }

variable "template_name" { 
  type = string 
}

variable "unattend_files" { 
  type = list(string)
}
variable "bridge" {
  type = string
}
variable "vlan_tag" {
  type = number
  default = null
}

variable "target_provider" {
  type    = string
}