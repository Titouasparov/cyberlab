variable "scenario_dir" {
  description = "Directory of the scenario, the one holding lab.json and groups.json"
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

# Must match the lab_bridge of the proxmox/lab module: this stack creates the bridge its VMs attach to
variable "lab_bridge" {
  type    = string
  default = "vmbrcyb"
}

variable "zone_id" {
  description = "8 characters max on Proxmox"
  type        = string
  default     = "cyblab"
}
