template_name  = "template-vyos-router"
vm_id = 400
os_iso_file    = "local:iso/vyos-1.5-rolling-202610131659-custom-amd64.iso"
target_storage = "super_data"

network_adapters = {
  "eth1" = { bridge = "vmbrlan", model = "virtio"}
}

# if none = no ssh
communicator = "none"

# If ssh is needed (set communicator):
ssh_host = "10.10.0.1"
gateaway = "10.10.0.254"

ssh_username = "vyos"
ssh_password = "vyos"

bastion = true

bios = "seabios"


boot_commands = [
    "<enter>",
    "<wait25s>",
  # LOGIN
    "vyos<enter>",       # Login
    "<wait2s>",
    "vyos<enter>",       # Password
    "<wait2s>",
  # INSTALLATION
    "install image<enter>",
    "<wait2s>",
    "Yes<enter>",        # Continue?
    "<wait2s>",
    "No<enter>",         # Name the image (default)
    "<wait1s>",
    "vyos<enter>",       # New password
    "<wait1s>",
    "vyos<enter>",       # Confirm password
    "<wait1s>",
    "<enter>",           # Console to use default
    "<wait1s>",
    "<enter>",           # Install on default drive (sda/vda)
    "<wait1s>",
    "Yes<enter>",        # Destroy data?
    "<wait5s>",
    "<enter>",           # Partition (default)
    "<wait2s>",
    "<enter>",           # Accept partition size
    "<wait2s>",
    "<enter>",           # GRUB default drive
    "<wait10s>",         # Wait for installation files copy
  # shutdown
    "poweroff<enter>",      
    "<wait2s>",
    "yes<enter>",      
    "<wait10s>",
  ]