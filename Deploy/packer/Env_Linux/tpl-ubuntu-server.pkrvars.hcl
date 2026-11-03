template_name  = "template-ubuntu-server"
vm_id = 410
target_provider = "proxmox"

os_iso_file    = "local:iso/ubuntu-26.04.1-live-server-amd64.iso"
target_storage = "super_data"

network_adapters = {
  "eth1" = { bridge = "vmbr0", model = "virtio"}
}

use_cloud_init = true
cloud_init = true

qemu = true
ssh_username = "ubuntu"
ssh_password = "ubuntu"

boot_wait    = "10s"

boot_commands = [
  "c<wait3>",
  "linux /casper/vmlinuz autoinstall quiet ---<enter><wait>",
  "initrd /casper/initrd<enter><wait>",
  "boot<enter>"
]