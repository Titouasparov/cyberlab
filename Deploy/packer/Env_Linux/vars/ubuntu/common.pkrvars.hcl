# What every Ubuntu template shares: the autoinstall sequence and the account Packer builds with.
# Stack it with a provider file and a template file:
#   -var-file=vars/ubuntu/base -var-file=vars/ubuntu/vmware -var-file=vars/ubuntu/web

use_cloud_init = true


ssh_username = "ubuntu"
ssh_password = "ubuntu"

boot_wait    = "10s"

boot_commands = [
  "c<wait3>",
  "linux /casper/vmlinuz autoinstall quiet ---<enter><wait>",
  "initrd /casper/initrd<enter><wait>",
  "boot<enter>"
]
