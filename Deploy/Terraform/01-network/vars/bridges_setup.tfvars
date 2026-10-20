zone_config = {
  type = "simple"
  id   = "labzone"
  ipam = "pve"
}

lab_bridge_name = "vmbrlab"

vnets = {
  "mgmt" = {
    name       = "vnmgmt"
    vlan_aware = false
    subnets = {
      "subnet_mgmt" = {
        address = "10.10.0.254/24"
        gateway = "10.10.0.254"
        snat    = true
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
}