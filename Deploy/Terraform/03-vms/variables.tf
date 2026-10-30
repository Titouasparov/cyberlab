variable "proxmox" {
  type = object({
    url       = string
    token_id  = string
    token     = string
    node_name     = string
    user      = string
    password  = string
  })
  sensitive = true
}

variable "linux_defaults" {
  description = "defaults for linux VMs"
  type = object({
    admin_user           = optional(string, "ubuntu")
    admin_password       = optional(string)
    ssh_keys             = optional(list(string), [])
    user_data_path       = optional(string)
    network_data_path    = optional(string)
    template_vars        = optional(any, {})
    snippets_datastore   = optional(string, "local")
    cloud_init_datastore = optional(string, "local-lvm")
  })
  default = {}
}

variable "windowsVMs" {
  type = map(object({
    vm_id          = number
    vm_name        = string
    template_id    = number
    scripts_to_run = optional(list(string), [])
    ip_address      = optional(string, "dhcp")
    gateway         = optional(string)
    data_store      = optional(string, "super_data")
    snippets_datastore   = optional(string, "local")
    cloud_init_datastore = optional(string, "local-lvm")
    network_interfaces = map(object({
      bridge      = string
      vlan_tag    = optional(number)
      model       = optional(string, "virtio")
      firewall    = optional(bool, false)
      mac_address = optional(string)
    })),

    # cloud init
    admin_username       = optional(string,"labadmin")
    admin_password       = optional(string,"P@ssw0rd123")
  }))
  default = {}
}

variable "linuxVMs" {
  type = map(object({
    vm_id       = optional(number)
    vm_name     = string
    template_id = number
    cpu_cores   = optional(number, 2)
    memory      = optional(number, 2048)

    gateway = optional(string)
    ip_address  = optional(string, "dhcp")
    network_interfaces = map(object({
      bridge      = string
      vlan_tag    = optional(number)
      model       = optional(string, "virtio")
      mac_address = optional(string)
    }))

    data_store = optional(string, "super_data")

    # cloud init
    admin_user           = optional(string)
    admin_password       = optional(string)
    ssh_keys             = optional(list(string))
    user_data_path       = optional(string)
    network_data_path    = optional(string)
    template_vars        = optional(any)
    snippets_datastore   = optional(string)
    cloud_init_datastore = optional(string)
  }))
  default = {}
}
