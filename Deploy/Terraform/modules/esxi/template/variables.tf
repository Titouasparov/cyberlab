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

variable "boot_firmware" {
  description = "Must match the bios of the Packer template: ovmf -> efi, seabios -> bios"
  type        = string
  default     = "bios"

  validation {
    condition     = contains(["efi", "bios"], var.boot_firmware)
    error_message = "boot_firmware must be efi or bios."
  }
}
