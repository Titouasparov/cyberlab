# ---------------------------------------------------------------------------
# Common (Proxmox + VMware)
# ---------------------------------------------------------------------------
variable "template_name" {
  type = string
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "os_iso_file" {
  type = string
  # proxmox : "local:iso/xxx.iso"  (ISO deja presente sur le stockage Proxmox)
  # vmware  : chemin local de l'ISO, relatif au dossier d'ou tu lances packer
}

variable "cores" {
  type    = number
  default = 2
}

variable "memory" {
  type    = number
  default = 4096
}

variable "disk_size" {
  type    = string
  default = "60G"
}

variable "unattend_files" {
  type    = list(string)
  default = []
}

# Scripts PowerShell communs a tous les providers (executes en dernier)
variable "provisioning_scripts" {
  type    = list(string)
  default = []
}

variable "script_directory"{
  type = string
  default = null
}

# Scripts PowerShell propres a un provider (executes en premier), ex: VMware Tools
variable "provider_scripts" {
  type    = list(string)
  default = []
}

variable "cloud_init_conf" {
  type = string
}

variable "boot_wait" {
  type    = string
  default = "3s"
}

# Touches envoyees pour passer le "Press any key to boot from CD or DVD"
variable "boot_commands" {
  type    = list(string)
  default = ["<spacebar><wait><spacebar><wait><spacebar><wait><spacebar>"]
}

variable "winrm_timeout" {
  type    = string
  default = "1h"
}

# IP a joindre pour WinRM. null = Packer la decouvre tout seul
# (guest agent sous Proxmox, baux DHCP de vmnet sous VMware).
variable "build_ip" {
  type    = string
  default = null
}

# ---------------------------------------------------------------------------
# Proxmox
# ---------------------------------------------------------------------------
variable "proxmox" {
  type = object({
    api_url   = string
    token_id  = string
    token     = string
    node_name = string
    user      = optional(string)
    host      = optional(string)
    password  = optional(string)
  })
  sensitive = true
  default = {
    api_url   = ""
    token_id  = ""
    token     = ""
    node_name = ""
  }
}

variable "target_storage" {
  type    = string
  default = null
}

variable "vm_id" {
  type    = number
  default = null
}

variable "bridge" {
  type    = string
  default = null
}

variable "vlan_tag" {
  type    = number
  default = null
}

# ---------------------------------------------------------------------------
# VMware (Workstation)
# ---------------------------------------------------------------------------
variable "headless" {
  type    = bool
  default = false
}

variable "bios" {
  type    = string
  default = "ovmf" # ovmf -> firmware efi, autre -> bios
}

# windows2019srvnext-64 = Server 2019 / 2022 ; windows9-64 = Windows 10 ; windows11-64 = Windows 11
variable "guest_os_type" {
  type    = string
  default = "windows2019srvnext-64"
}

variable "hw_version" {
  type    = number
  default = 19
}

# nat | bridged | hostonly
variable "vmware_network" {
  type    = string
  default = "nat"
}

# e1000e et lsisas1068 ont un pilote integre a Windows (pas besoin de pilote au setup)
variable "vmware_nic_type" {
  type    = string
  default = "e1000e"
}

variable "vmware_scsi_type" {
  type    = string
  default = "lsisas1068"
}

# attach  = ISO VMware Tools montee en CD-ROM pendant le build (rapide)
# upload  = ISO copiee dans la VM via WinRM (lent : ~136 Mo en base64)
# disable = pas de Tools
variable "vmware_tools_mode" {
  type    = string
  default = "attach"
}

# ISO VMware Tools Windows sur l'hote (installee avec Workstation)
variable "vmware_tools_iso" {
  type    = string
  default = "/usr/lib/vmware/isoimages/windows.iso"
}

# sysprep command, run from a scheduled task : Packer waits for the shutdown command to end over WinRM,
# and generalize drops the NIC, which fails the build if sysprep runs inside the WinRM session
variable "vmware_shutdown_command" {
  type    = string
  default = "schtasks /Create /F /TN packer-sysprep /SC ONCE /ST 00:00 /RU SYSTEM /RL HIGHEST /TR \"cmd /c schtasks /Delete /F /TN packer-sysprep & C:\\Windows\\System32\\Sysprep\\sysprep.exe /generalize /oobe /shutdown /quiet /unattend:C:\\sysprep-unattend.xml\" && schtasks /Run /TN packer-sysprep"
}

variable "vmware_shutdown_timeout" {
  type    = string
  default = "45m"
}

# Output root (override with -var output_root=/path)
variable "output_root" {
  type    = string
  default = null
}

locals {
  output_dir = "${coalesce(var.output_root, "${path.root}/../output")}/${var.template_name}"
}
