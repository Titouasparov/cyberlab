source "proxmox-iso" "base-linux" {
    # Connection to host
    proxmox_url              = var.proxmox.api_url
    username                 = var.proxmox.token_id
    token                    = var.proxmox.token
    node                     = var.proxmox.node_name
    insecure_skip_tls_verify = true

    # Template name
    template_name = var.template_name
    vm_id = var.vm_id

    # Specs
    cores = var.cores
    memory = var.memory
    os = "l26"
    machine     = "q35"
    bios        = var.bios
    qemu_agent = var.qemu


    # Start a local web server for the vm to get scripts without internet
    # http_directory = var.http_directory

    # Disks
    boot = "order=scsi0;ide2"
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

    efi_config {
        efi_storage_pool  = var.target_storage
        pre_enrolled_keys = false
        efi_type          = "4m"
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

    communicator = var.communicator

    ssh_bastion_host     = var.proxmox.host
    ssh_bastion_username = var.proxmox.user
    ssh_bastion_password = var.proxmox.password
    
    ssh_username = var.ssh_username
    ssh_password = var.ssh_password
    ssh_host = var.ssh_host
    ssh_timeout  = "20m"

    boot_wait    = "20s"
    boot_command = [
    for cmd in var.boot_commands : replace(
        replace(cmd, "__IP_INSTALL__", var.ssh_host != null ? var.ssh_host : ""),
        "__GATEWAY__", var.gateaway != null ? var.gateaway : ""
        )
    ]
}