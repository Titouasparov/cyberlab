template_name  = "template-ubuntu-server"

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