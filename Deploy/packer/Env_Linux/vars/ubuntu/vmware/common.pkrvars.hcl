# The VMware build network, shared by every Ubuntu template. The address Packer reaches the VM on
# comes from template_index, so nothing here changes when a template is added
os_iso_file = "packer/isos/ubuntu-26.04.1-live-server-amd64.iso"

network_adapters = {
  "nic0" = { bridge = "nat" }
}

communicator = "ssh"
static_gateway = "192.168.254.2"
headless = true
