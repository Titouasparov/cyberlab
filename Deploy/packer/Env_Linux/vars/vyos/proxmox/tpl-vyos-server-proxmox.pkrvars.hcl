template_name  = "template-vyos-router"
vm_id = 400
os_iso_file    = "local:iso/vyos-1.5-rolling-202610131659-custom-amd64.iso"
target_storage = "super_data"
target_provider = "proxmox"

network_adapters = {
  "eth1" = { bridge = "vmbrlan", model = "virtio"}
}

# if none = no ssh
communicator = "none"

# If ssh is needed (set communicator):
ssh_host = "10.10.0.1"
gateaway = "10.10.0.254"

bastion = true

