zone_config = {
  type = "vlan"
  id   = "labzone"
  ipam = "pve"
}

bridges= {
  "vmbrlab": {
    address = "10.10.0.254/24"
    vlan_aware = true
    snat = true
  }
}

lab_bridge_name = "vmbrlab"

vnets = {

  # vlan DMZ 
  "dmz" = {
    name       = "vldmz"    
    tag = 10
    subnets = {
      "subnet_dmz" = {
        address = "10.20.0.254/24"
      }
    }
  },

  # intra vlan
  "intra" = {
    name       = "vlintra"
    vlan_aware = false
    tag = 20
    subnets = {
      "subnet_intra" = {
        address = "10.30.0.254/24"
      }
    }
  }
}
