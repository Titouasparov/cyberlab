variable "proxmox" {
  type = object({
    url       = string
    token_id  = string
    token     = string
    node_name = string
    host      = string
  })
  sensitive = true
}
