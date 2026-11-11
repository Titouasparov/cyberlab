template_name = "tpl-win2022-mssql"

os_iso_file = "packer/build/SERVER_EVAL_x64FRE_en-us.iso"

guest_os_type = "windows2019srvnext-64"   # Server 2019 / 2022
vmware_network = "nat"

headless = false

provider_scripts = [
  "scripts/common/InstallVMwareTools.ps1"
]

script_directory="mssql"

boot_wait     = "2s"
boot_commands = ["<spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar>"]

# Si Packer ne trouve pas l'IP de la VM dans les baux DHCP de vmnet8 :
# build_ip = "192.168.254.50"
