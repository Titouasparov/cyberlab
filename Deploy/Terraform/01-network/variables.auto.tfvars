vnets = {
  # 1. Réseau de Transit / Management (avec SNAT et DHCP Proxmox)
  "mgmt" = {
    name       = "vnmgmt"
    vlan_aware = false
    #host_untagged_address = "10.10.0.254"
    subnets = {
      "subnet_mgmt" = {
        address = "10.10.0.254/24"
        gateway = "10.10.0.254"
        snat    = true
        # dhcp_range = {
        #   start_address = "10.10.0.100"
        #   end_address   = "10.10.0.150"
        # }
      }
    }
  },

  # 2. Réseau DMZ 
  "dmz" = {
    name       = "vndmz"
    vlan_aware = false
    
    subnets = {
      "subnet_dmz" = {
        address = "10.20.0.254/24"
        snat    = false
      }
    }
  },

  # 3. Réseau Interne
  "intra" = {
    name       = "vnintra"
    vlan_aware = false
    
    subnets = {
      "subnet_intra" = {
        address = "10.30.0.254/24"
        snat    = false
      }
    }
  }
  # host_vlans = [
  #   {
  #     vlan_id = 10
  #     address = "10.10.0.254/24"
  #     comment = "management"
  #   }
  # ]
}
