# esxi_guest.clone_from_vm runs ovftool on the Terraform host, so each clone would go down from and back
# up to the ESXi. Here the disks are copied by vmkfstools on the ESXi itself, over SSH.
# A change of CPU, memory, NIC or guestinfo replaces the VM.

locals {
  # Every NIC keeps the static MAC computed by topology: netplan finds the Linux NICs by it, VyOS pins
  # its interface names to it (the names and the order of detection are not guaranteed), the DHCP server
  # reserves the addresses on it, and the facts of the lab then describe what the VMs really use
  nics = var.nics

  # The default route and the DNS only go through the main interface: static on it, or from its lease.
  # A secondary NIC on DHCP ignores the routes and DNS of its lease
  netplan_ethernets = {
    for index, nic in local.nics : "nic${index}" => {
      for key, value in {
        match             = { macaddress = nic.mac }
        addresses         = nic.dhcp || nic.address == null ? null : [nic.address]
        dhcp4             = nic.dhcp ? true : null
        "dhcp4-overrides" = nic.dhcp && index != 0 ? { "use-routes" = false, "use-dns" = false } : null
        nameservers       = index == 0 && !nic.dhcp ? { addresses = var.dns } : null
        routes            = index == 0 && !nic.dhcp ? [{ to = "default", via = var.gateway }] : null
      } : key => value if value != null
    }
  }

  windows_user_data = var.os != "windows" ? null : templatefile("${path.module}/../../../cloud-init/windows-user-data.ps1.tftpl", {
    hostname = var.hostname
    script_contents = [
      templatefile("${path.module}/templates/windows-network.ps1.tftpl", {
        nics    = local.nics
        gateway = var.gateway
        dns     = var.dns
      })
    ]
  })

  user_data = {
    vyos = var.os != "vyos" ? null : templatefile("${path.module}/../../../cloud-init/vyos-user-data.yaml.tftpl", {
      commands = var.commands
    })
    linux = var.os != "linux" ? null : templatefile("${path.module}/templates/linux-user-data.yaml.tftpl", {
      hostname       = var.hostname
      admin_user     = var.admin_user
      admin_password = var.admin_password
      ssh_keys       = var.ssh_keys
    })
    windows = local.windows_user_data
  }

  metadata = merge(
    {
      "instance-id"    = var.hostname
      "local-hostname" = var.hostname
    },
    var.os != "linux" ? {} : {
      network = {
        version   = 2
        ethernets = local.netplan_ethernets
      }
    },
    var.os != "windows" ? {} : {
      "admin-username" = var.admin_user
      "admin-password" = var.admin_password
    },
  )

  guestinfo = {
    "metadata"          = base64encode(yamlencode(local.metadata))
    "metadata.encoding" = "base64"
    "userdata"          = base64encode(local.user_data[var.os])
    "userdata.encoding" = "base64"
  }

  clone_script = templatefile("${path.module}/templates/clone.sh.tftpl", {
    name      = var.name
    template  = var.template
    datastore = var.datastore
    # need to specify the firmware because the template is BIOS and the VM is EFI, otherwise it boots to the EFI boot manager
    firmware = var.os == "vyos" ? "bios" : "efi"
    # set the guest os because the template is linux and the VM is windows, otherwise it boots to the EFI boot manager
    guest_os  = var.os == "linux" ? "ubuntu-64" : null
    cpus      = var.cpus
    memory    = var.memory
    nics      = local.nics
    nic_type  = var.nic_type
    guestinfo = local.guestinfo
  })

  destroy_script = templatefile("${path.module}/templates/destroy.sh.tftpl", {
    name      = var.name
    datastore = var.datastore
  })
}

resource "terraform_data" "vm" {
  triggers_replace = sha256(local.clone_script)

  # Only self is available at destroy time, in the connection block too: the SSH details and the
  # rendered destroy script are kept in the state rather than read from the variables
  input = {
    host     = var.esxi_host
    user     = var.ssh_user
    password = var.ssh_password
    destroy  = local.destroy_script
  }

  # The host key is not checked (the communicator only verifies it when host_key is set). 
  connection {
    type     = "ssh"
    host     = nonsensitive(self.input.host)
    user     = nonsensitive(self.input.user)
    password = nonsensitive(self.input.password)
    timeout  = "2m"

    # The communicator uploads the script with scp before running it
    script_path = "/tmp/terraform_%RAND%.sh"
  }

  provisioner "remote-exec" {
    inline = [nonsensitive(local.clone_script)]
  }

  provisioner "remote-exec" {
    when   = destroy
    inline = [nonsensitive(self.input.destroy)]
  }
}
