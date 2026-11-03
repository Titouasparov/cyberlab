template_name = "tpl-win2022-server"
vm_id = 200
target_provider = "proxmox"
admin_password           = "Cy83rc0rp!hsqwQ"
os_iso_file = "local:iso/SERVER_EVAL_x64FRE_en-us.iso"
cores         = 2
memory        = 4096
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
bridge = "vlintra"
target_storage= "super_data"