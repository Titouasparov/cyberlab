# What the Windows 10 workstation templates share: the answer files, the build account, the specs.
# Stack it with a provider file and a template file, in this order:
#   -var-file=vars/winenterprise/common -var-file=vars/winenterprise/vmware/common \
#   -var-file=vars/winenterprise/templates/workstation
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
