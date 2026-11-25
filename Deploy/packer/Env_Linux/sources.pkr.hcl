locals {
  disk_size_mb = parseint(trimsuffix(var.disk_size, "G"), 10) * 1024

  # One number per template: its Proxmox id and the address the VMware build reaches it on follow
  # from it, so a var file never repeats where the build machinery puts things. Either stays
  # overridable, which is how the VyOS template keeps its own id
  vm_id    = var.vm_id != null ? var.vm_id : 410 + var.template_index
  ssh_host = var.ssh_host != null ? var.ssh_host : "192.168.254.${50 + var.template_index}"


  # user data for cloud init
  user_data_vmware = templatefile(abspath("${path.root}/Cloud-init/user-data.pkrtpl.hcl"), {
    # null = dhcp for packer provisionning. Rendered on every build, including Proxmox where ssh_host
    # comes without static_gateway: the template cannot render a static address without a gateway
    static_ip      = var.static_gateway != null ? local.ssh_host : null
    static_prefix  = 24
    static_gateway = var.static_gateway
    static_dns     = ["1.1.1.1"]
  })

  user_data_proxmox = templatefile(abspath("${path.root}/Cloud-init/user-data.pkrtpl.hcl"), {
    static_ip      = null
    static_prefix  = 24
    static_gateway = null
    static_dns     = []
  })

}

source "proxmox-iso" "base-linux" {
    # Connection to host
    proxmox_url              = var.proxmox.api_url
    username                 = var.proxmox.token_id
    token                    = var.proxmox.token
    node                     = var.proxmox.node_name
    insecure_skip_tls_verify = true

    # Template name
    template_name = var.template_name
    vm_id = local.vm_id

    # Specs
    cores = var.cores
    memory = var.memory
    os = "l26"
    machine     = "q35"
    bios        = var.bios
    qemu_agent = var.qemu

    # cloud init
    cloud_init = var.use_cloud_init
    cloud_init_storage_pool = var.target_storage

    # Disks
    boot = "order=scsi0;ide2"
    scsi_controller = "virtio-scsi-single"

    disks {
        type         = "scsi"
        disk_size    = var.disk_size
        storage_pool = var.target_storage
    }

    # Set up the boot iso
    boot_iso {
        iso_file = var.os_iso_file
        unmount = true
        iso_checksum     = "none"  
        iso_storage_pool = "local"
    }

    # UEFI only: a seabios template must not carry an efidisk0
    dynamic "efi_config" {
        for_each = var.bios == "ovmf" ? [1] : []
        content {
            efi_storage_pool  = var.target_storage
            pre_enrolled_keys = false
            efi_type          = "4m"
        }
    }

    # Add interfaces
    dynamic "network_adapters" {
        for_each = var.network_adapters
        
        content {
            bridge      = network_adapters.value.bridge
            model       = network_adapters.value.model
            vlan_tag    = network_adapters.value.vlan_tag
            mac_address = network_adapters.value.mac_address
            firewall    = network_adapters.value.firewall
        }
    }

    # Cloud init cd files
    dynamic "additional_iso_files" {
        for_each = var.use_cloud_init ? [1] : []
        content {
              cd_label = "cidata"
              cd_content = {
                  "user-data" = local.user_data_proxmox
                  "meta-data" = file(abspath("${path.root}/Cloud-init/meta-data"))
              }
            iso_storage_pool = "local"
            unmount      = true
        }
    }

    # communicator used for remote connections (only for build)
    communicator = var.communicator

    # if a jump is needed to reach the VM, use the following settings
    ssh_bastion_host     = var.bastion ? var.proxmox.host     : null
    ssh_bastion_username = var.bastion ? var.proxmox.user     : null
    ssh_bastion_password = var.bastion ? var.proxmox.password : null

    # set up the ssh connection to the VM if needed (only for build)
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
    ssh_host = var.ssh_host
    ssh_timeout  = "20m"

    boot_wait    = var.boot_wait
    boot_command = var.boot_commands
}



source "vmware-iso" "base-linux" {
  vm_name          = var.template_name
  output_directory = "${path.root}/output/${var.template_name}"
  headless         = var.headless
  format = "ova" 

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

  # Network
  network                        = values(var.network_adapters)[0].bridge
  network_adapter_type           = "vmxnet3"
  vmx_remove_ethernet_interfaces = true

  # Cloud-init
  cd_label = var.use_cloud_init ? "cidata" : null
  cd_content = var.use_cloud_init ? {
    "user-data" = local.user_data_vmware
    "meta-data" = file(abspath("${path.root}/Cloud-init/meta-data"))
  } : null

  # Communicator (build uniquement)
  communicator = var.communicator
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_host     = local.ssh_host
  ssh_timeout  = "20m"

  # Arrêt assuré par le poweroff du boot_command (communicator = "none")
  shutdown_timeout = "5m"

  # Boot
  boot_wait    = var.boot_wait
  boot_command = var.boot_commands

  # shutdown
  shutdown_command = "echo 'packer' | sudo -S shutdown -P now"
}