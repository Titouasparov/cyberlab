variable "proxmox" {
  type = object({
    url       = string
    user      = string
    password  = string
    token_id  = string
    token     = string
    node_name     = string
  })
  sensitive = true
}


variable "username" {
  type    = string
  default = ""
}

variable "password" {
  type      = string
  sensitive = true
  default   = ""
}

variable "datastore"{
    type = string
    default = "super_data"
}
