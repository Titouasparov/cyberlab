# The Proxmox storage and network, shared by every Ubuntu template. The VM id comes from
# template_index

os_iso_file    = "local:iso/ubuntu-26.04.1-live-server-amd64.iso"
target_storage = "super_data"


network_adapters = {
  "eth1" = { bridge = "vmbr0", model = "virtio"}
}
qemu = true
