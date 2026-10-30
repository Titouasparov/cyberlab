windowsVMs = {
  # "dc" = {
  #   vm_id          = 300
  #   vm_name        = "dc-01"
  #   template_id    = 200
  #   scripts_to_run = ["install-python.ps1"]
  #   gateway = "10.30.0.1"

  #   ip_address = "10.30.0.10/24"
  #   network_interfaces = {
  #     "nic0_lab" = {
  #       bridge     = "vlintra"
  #     }
  #   }
  # },
  "wk" = {
    vm_id          = 301
    vm_name        = "wk-01"
    template_id    = 201
    scripts_to_run = ["init_network.ps1"]
    gateway = "10.30.0.1"
    ip_address = "10.30.0.11/24"
    network_interfaces = {
      "nic0_lab" = {
        bridge     = "vlintra"
      }
    }
  }
  # "SQL-01" = {
  #   vm_id          = 302
  #   vm_name        = "SQL-01"
  #   template_id    = 201
  #   scripts_to_run = []
  #   gateway = "10.30.0.1"
  #   ip_address = "10.30.0.79/24"
  #   network_interfaces = {
  #     "nic0_lab" = {
  #       bridge     = "vlintra"
  #     }
  #   }
  # }
}

# linuxVMs = {
#   "linux-infra" = {
#     vm_id       = 501
#     vm_name     = "dmz"
#     template_id = 410
#     ip_address = "10.20.0.10/24"
#     gateway = "10.20.0.1"
#     network_interfaces = {
#       "eth1" = {
#         bridge     = "vldmz"
#       }
#     }
#     admin_user     = "ubuntu"
#     admin_password = "ubuntu"

#     network_data_path = "cloud-init/dmz/network-data.yaml"
#   }
# }
