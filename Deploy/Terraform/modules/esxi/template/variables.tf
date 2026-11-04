variable "name" {
  type = string
}

variable "datastore" {
  type = string
}

variable "ova_path" {
  type = string
}

variable "network" {
  description = "Any existing port group, the clones get their own NICs"
  type        = string
}
