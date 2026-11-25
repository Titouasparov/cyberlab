# What every VyOS template shares: the interactive install sequence and the default account.
# Stack it with a provider file and a template file, in this order:
#   -var-file=vars/vyos/common -var-file=vars/vyos/vmware/common -var-file=vars/vyos/templates/router
bios = "ovmf"


ssh_username = "vyos"
ssh_password = "vyos"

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
