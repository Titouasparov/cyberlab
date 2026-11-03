template_name = "wk-win"
vm_id = 201
target_provider = "proxmox"
admin_password           = "Cy83rc0rp!hsqwQ"
os_iso_file = "local:iso/Win10-entreprise.iso"
cores         = 2
memory        = 4096
unattend_files = [
  "unattend/wk/autounattend.xml",
  "scripts/common/winsetup.ps1",
  "unattend/sysprep-unattend.xml"
]
provisioning_scripts = [
  "scripts/common/InstallCloudInit.ps1"
]
cloud_init_conf = "Cloud-init/cloud-init.conf"
bridge = "vlintra"
target_storage= "super_data"