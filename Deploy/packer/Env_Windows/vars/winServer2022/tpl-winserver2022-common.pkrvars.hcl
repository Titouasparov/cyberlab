# Commun Proxmox + VMware : Windows Server 2022
template_name  = "tpl-win2022-server"
admin_password = "Cy83rc0rp!hsqwQ"
cores          = 2
memory         = 4096

unattend_files = [
  "unattend/server/autounattend.xml",
  "scripts/common/winsetup.ps1",
  "unattend/sysprep-unattend.xml"
]
provisioning_scripts = [
  "scripts/dc/InstallADTools.ps1",
  "scripts/common/InstallCloudInit.ps1"
]
cloud_init_conf = "Cloud-init/cloud-init.conf"
