vm_id = 410

os_iso_file    = "local:iso/ubuntu-26.04.1-live-server-amd64.iso"
target_storage = "super_data"


network_adapters = {
  "eth1" = { bridge = "vmbr0", model = "virtio"}
}
qemu = true