# What both Windows Server 2022 templates share: the answer files, the build account and the specs.
# Stack it with a provider file and a template file, in this order:
#   -var-file=vars/winserver2022/common -var-file=vars/winserver2022/vmware/common \
#   -var-file=vars/winserver2022/templates/server
admin_password = "Cy83rc0rp!hsqwQ"
cores          = 2
memory         = 4096

unattend_files = [
  "unattend/server/autounattend.xml",
  "scripts/common/winsetup.ps1",
  "unattend/sysprep-unattend.xml"
]
provisioning_scripts = [
  "scripts/common/InstallCloudInit.ps1"
]
cloud_init_conf = "Cloud-init/cloud-init.conf"
