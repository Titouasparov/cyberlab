variable "esxi_hosts" {
  description = "One hypervisor per Terraform workspace; the key is the workspace name"
  type = map(object({
    esxi_host = string
    username  = string
    password  = string
  }))
  sensitive = true
}

variable "datastore" {
  type = string
}

variable "wan_network" {
  type    = string
  default = "VM Network"
}

variable "template_dir_path" {
  description = "Path to the directory containing the Packer templates"
  type        = string
}

variable "templates" {
  description = "Template key used in lab.json => VM name on the ESXi and OVA built by packer, relative to this stack"
  type = map(object({
    name = string
    ova  = optional(string)
  }))
}
