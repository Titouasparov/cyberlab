variable "scenario" {
  description = "Folder in Deploy/scenarios holding lab.json and groups.json"
  type        = string
}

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

# Different from vmbrlab and vlabzone so that this stack can live next to 01-network
variable "lab_bridge" {
  type    = string
  default = "vmbrcyb"
}

variable "zone_id" {
  description = "8 characters max on Proxmox"
  type        = string
  default     = "cyblab"
}
