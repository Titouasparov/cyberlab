  # Convert paths to absolute paths for Packer to find the files
  locals {
    unattend_files_abs       = [for f in var.unattend_files : "${path.root}/${f}"]
    provisioning_scripts_abs = [for f in var.provisioning_scripts : "${path.root}/${f}"]
    cloud_init_conf_abs      = "${path.root}/${var.cloud_init_conf}"
  }
  
source "proxmox-iso" "base-windows" {
  template_name  = var.template_name
  vm_id = var.vm_id
  
  #Proxmox connexion
  proxmox_url              = var.proxmox.api_url
  username                 = var.proxmox.token_id
  token                    = var.proxmox.token
  node                     = var.proxmox.node_name
  insecure_skip_tls_verify = true

  # Specs
  os          = "win11"
  machine     = "q35"
  bios        = "ovmf"
  cpu_type    = "host"
  cores   = var.cores
  memory  = var.memory
  qemu_agent  = true

  # Cloud init for sending commands
  cloud_init = true
  cloud_init_storage_pool = var.target_storage

  scsi_controller = "virtio-scsi-pci"

  efi_config {
    efi_storage_pool  = var.target_storage
    pre_enrolled_keys = true
    efi_type          = "4m"
  }

  # ISO
  boot_iso {
    type             = "sata"
    iso_file         = var.os_iso_file
    #iso_url          = "https://go.microsoft.com/fwlink/p/?LinkID=2195280&clcid=0x409&culture=en-us&country=US"
    iso_checksum     = "none"  
    iso_storage_pool = "local"
    unmount          = true
  }

  network_adapters {
    model = "virtio"
    bridge   = var.bridge
    firewall = false
    vlan_tag = var.vlan_tag
  }

  disks {
  type              = "scsi"
  disk_size         = "60G"
  storage_pool      = var.target_storage
  }

  additional_iso_files {
    type             = "sata"
    cd_label         = "UNATTEND"
    iso_storage_pool = "local"
    unmount          = true
    cd_files = local.unattend_files_abs
  }

  # Virtio
  additional_iso_files {
    type             = "sata"
    iso_url         = "https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.302-1/virtio-win-0.1.302.iso"
    iso_storage_pool = "local"
    iso_checksum = "none"
    unmount          = true
  }


  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_use_ssl  = false
  winrm_insecure = true
  winrm_timeout  = "1h"
  
  # Avoid being blocked on the first screen
  boot_wait    = "3s"
  boot_command = ["<spacebar><wait><spacebar><wait><spacebar><wait><spacebar>"]

}

source "vsphere-iso" "base-windows" {
  # Connexion vCenter / ESXi
  vcenter_server      = var.esxi.api_url
  username            = var.esxi.username
  password            = var.esxi.password
  insecure_connection = true

  # Placement
  datacenter          = var.esxi.datacenter
  cluster             = var.esxi.cluster_name
  host                = var.esxi.esxi_host
  datastore           = var.target_storage
  folder              = var.esxi.folder_name

  # Template / VM Output
  vm_name             = var.template_name

  # Spécifications matérielles
  CPUs                = var.cores
  RAM                 = var.memory
  firmware            = "efi"
  guest_os_type       = "windows9_64Guest"
  
  # Disque système
  storage {
    disk_size            = "60G"
    disk_controller_type = "lsilogic-sas"
    datastore            = var.target_storage
  }

  # ISOs combinées (Windows + VirtIO dans un seul tableau)
  iso_paths = [
    "[${var.esxi.iso_datastore}] ${var.os_iso_file}",
    "[${var.esxi.iso_datastore}] virtio-win.iso"
  ]

  # Injection des fichiers de réponse (autounattend.xml) via disquette
  floppy_files = local.unattend_files_abs

  # Configuration Réseau
  network_adapters {
    network      = var.bridge
    network_card = "vmxnet3"
  }

  # Communicator (WinRM)
  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_use_ssl  = false
  winrm_insecure = true
  winrm_timeout  = "1h"

  boot_wait    = "3s"
  boot_command = ["<spacebar><wait><spacebar><wait><spacebar><wait><spacebar>"]
}