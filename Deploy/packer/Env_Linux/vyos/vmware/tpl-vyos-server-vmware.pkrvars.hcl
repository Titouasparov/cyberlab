# vars/vyos.vmware.pkrvars.hcl
os_iso_file = "C:\\Users\\beauv\\Documents\\Virtual Machines\\Shared\\vyos-999.202611030907-generic-amd64.iso"

network_adapters = {
  "nic0" = { bridge = "nat" }
}

ssh_host = "192.168.5.10"
gateaway = "192.168.5.1"
