locals {
  # Chemins absolus : file()/templatefile() et le plugin ne resolvent pas les chemins
  # relatifs de la meme facon, abspath() evite le doublon packer/Env_Windows/packer/Env_Windows
  unattend_files_abs       = [for f in var.unattend_files : abspath("${path.root}/${f}")]
  script_dir_files = var.script_directory == null ? [] : [
    for f in sort(fileset(abspath("${path.root}/scripts/${var.script_directory}"), "*.ps1")) :
    "scripts/${var.script_directory}/${f}"
  ]
  provisioning_scripts_abs = [for f in concat(var.provider_scripts, var.provisioning_scripts, local.script_dir_files) : abspath("${path.root}/${f}")]
  cloud_init_conf_abs      = abspath("${path.root}/${var.cloud_init_conf}")

  disk_size_mb = parseint(trimsuffix(var.disk_size, "G"), 10) * 1024

  # MAC unique a chaque build (plage VMware statique 00:50:56:00:00:00 -> 00:50:56:3F:FF:FF)
  uid = uuidv4()
  mac = format("00:50:56:%02x:%02x:%02x",
    parseint(substr(local.uid, 0, 2), 16) % 64,
    parseint(substr(local.uid, 2, 2), 16),
  parseint(substr(local.uid, 4, 2), 16))
}

# ---------------------------------------------------------------------------
# Proxmox
# ---------------------------------------------------------------------------
source "proxmox-iso" "base-windows" {
  template_name = var.template_name
  vm_id         = var.vm_id

  # Proxmox connexion
  proxmox_url              = var.proxmox.api_url
  username                 = var.proxmox.token_id
  token                    = var.proxmox.token
  node                     = var.proxmox.node_name
  insecure_skip_tls_verify = true

  # Specs
  os         = "win11"
  machine    = "q35"
  bios       = "ovmf"
  cpu_type   = "host"
  cores      = var.cores
  memory     = var.memory
  qemu_agent = true

  # Cloud init for sending commands
  cloud_init              = true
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
    iso_checksum     = "none"
    iso_storage_pool = "local"
    unmount          = true
  }

  network_adapters {
    model    = "virtio"
    bridge   = var.bridge
    firewall = false
    vlan_tag = var.vlan_tag
  }

  disks {
    type         = "scsi"
    disk_size    = var.disk_size
    storage_pool = var.target_storage
  }

  additional_iso_files {
    type             = "sata"
    cd_label         = "UNATTEND"
    iso_storage_pool = "local"
    unmount          = true
    cd_files         = local.unattend_files_abs
  }

  # Virtio
  additional_iso_files {
    type             = "sata"
    iso_url          = "https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.302-1/virtio-win-0.1.302.iso"
    iso_storage_pool = "local"
    iso_checksum     = "none"
    unmount          = true
  }

  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_use_ssl  = false
  winrm_use_ntlm = true
  winrm_insecure = true
  winrm_timeout  = var.winrm_timeout
  winrm_host     = var.build_ip

  # Avoid being blocked on the first screen
  boot_wait    = var.boot_wait
  boot_command = var.boot_commands
}

# ---------------------------------------------------------------------------
# VMware Workstation -> OVA (deployable sur ESXi / Workstation)
# ---------------------------------------------------------------------------
source "vmware-iso" "base-windows" {
  vm_name          = var.template_name
  output_directory = "${path.root}/output/${var.template_name}"
  headless         = var.headless
  format           = "ova"

  # ISO
  iso_url      = var.os_iso_file
  iso_checksum = "none"

  # Specs
  guest_os_type     = var.guest_os_type
  version           = var.hw_version
  cpus              = var.cores
  memory            = var.memory
  disk_size         = local.disk_size_mb
  disk_adapter_type = "scsi"
  firmware          = var.bios == "ovmf" ? "efi" : "bios"

  # Network : e100 for now and then change to vmxnet3 after the first reboot (VMware Tools installed)
  network                        = var.vmware_network
  network_adapter_type           = var.vmware_nic_type
  vmx_remove_ethernet_interfaces = true
  vmx_data = {
    "scsi0.virtualDev" = var.vmware_scsi_type
  }

  # Provisioning : Unattend + Cloud-init + Scripts
  cd_label = "UNATTEND"
  cd_files = local.unattend_files_abs

  # VMware Tools
  tools_mode          = var.vmware_tools_mode
  tools_source_path   = var.vmware_tools_mode == "attach" ? var.vmware_tools_iso : null
  tools_upload_flavor = var.vmware_tools_mode == "upload" ? "windows" : null
  tools_upload_path   = var.vmware_tools_mode == "upload" ? "C:\\Windows\\Temp\\windows.iso" : null

  # Communicator (build)
  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.admin_password
  winrm_use_ssl  = false
  winrm_use_ntlm = true
  winrm_insecure = true
  winrm_timeout  = var.winrm_timeout
  winrm_host     = var.build_ip

  # Le sysprep fait aussi l'arret : Packer attend que la VM s'eteigne
  shutdown_command = var.vmware_shutdown_command
  shutdown_timeout = var.vmware_shutdown_timeout

  # Boot
  boot_wait    = var.boot_wait
  boot_command = var.boot_commands
}
