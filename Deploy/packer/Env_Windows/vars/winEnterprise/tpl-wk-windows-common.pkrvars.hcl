# Commun Proxmox + VMware : poste Windows 10
template_name  = "wk-win"
admin_password = "Cy83rc0rp!hsqwQ"
cores          = 2
memory         = 4096

unattend_files = [
  "unattend/wk/autounattend.xml",
  "scripts/common/winsetup.ps1",
  "unattend/sysprep-unattend.xml"
]
provisioning_scripts = [
  "scripts/common/InstallCloudInit.ps1"
]
cloud_init_conf = "Cloud-init/cloud-init.conf"
