# The VMware guest type, network and ISO of a Windows 10 build
os_iso_file = "packer/isos/Win10-entreprise.iso"

guest_os_type  = "windows9-64"   # Windows 10 x64
vmware_network = "nat"

headless = true

provider_scripts = [
  "scripts/common/InstallVMwareTools.ps1"
]

boot_wait     = "2s"
boot_commands = ["<spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar><wait><spacebar>"]

# Si Packer ne trouve pas l'IP de la VM dans les baux DHCP de vmnet8 :
# build_ip = "192.168.254.50"
