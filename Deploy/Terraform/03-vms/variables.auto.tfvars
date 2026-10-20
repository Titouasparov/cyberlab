WindowsVMs = {
  "dc" = {
    vm_id      = 300
    vm_name    = "dc-01"
    ip_address = "192.168.1.191/24"
    bridge = "vmbr_lab"
    vlan_tag = 30
    scripts_to_run     = ["install-python.ps1"]
    template_id = 200
  }
  # "wks01" = {
  #   vm_id      = 301
  #   vm_name    = "WKS01"
  #   ip_address = "192.168.1.192/24"
  #   script     = "scripts/wks01-install.ps1"
  #   template_id = 201
  # },
  # "DMZ" = {
  #   vm_id      = 302
  #   vm_name    = "DMZ01"
  #   ip_address = "192.168.1.193/24"
  #   script     = "scripts/wks01-install.ps1"
  # }
}