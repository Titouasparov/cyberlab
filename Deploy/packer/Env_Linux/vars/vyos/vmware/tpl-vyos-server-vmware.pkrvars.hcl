# vars/vyos.vmware.pkrvars.hcl
os_iso_file = "packer/isos/vyos-999.202611030907-generic-amd64.iso"

network_adapters = {
  "nic0" = { bridge = "nat" }
}

communicator = "none"
headless = true
