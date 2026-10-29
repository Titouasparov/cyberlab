# windowsVMs = {
#   "dc" = {
#     vm_id          = 300
#     vm_name        = "dc-01"
#     template_id    = 200
#     scripts_to_run = ["install-python.ps1"]
#     gateway = "10.30.0.1"

#     ip_address = "10.30.0.10/24"
#     network_interfaces = {
#       "nic0_lab" = {
#         bridge     = "vmbrlab"
#         vlan_tag   = 20
#       }
#     }
#   }
# }

linuxVMs = {
  "linux-infra" = {
    vm_id       = 501
    vm_name     = "dmz"
    template_id = 410
    ip_address = "10.20.0.10/24"
    gateway = "10.20.0.1"
    network_interfaces = {
      "eth1" = {
        bridge     = "vldmz"
      }
    }
    admin_user     = "ubuntu"
    admin_password = "ubuntu"

    network_data_path = "cloud-init/dmz/network-data.yaml"
  }
}
