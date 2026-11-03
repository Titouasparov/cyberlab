# vars/vyos.vmware.pkrvars.hcl
os_iso_file = "packer/build/ubuntu-26.04.1-live-server-amd64.iso"

network_adapters = {
  "nic0" = { bridge = "nat" }
}

communicator = "ssh"
ssh_host = "192.168.254.50"
static_gateway = "192.168.254.2"
headless = true