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
    linux = var.os != "linux" ? null : templatefile("${path.module}/../../../cloud-init/linux-user-data.yaml.tftpl", {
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

  guest_os = lookup({ linux = "ubuntu-64", vyos = "debian11-64" }, var.os, null)

  clone_script = templatefile("${path.module}/templates/clone.sh.tftpl", {
    name      = var.name
    template  = var.template
    datastore = var.datastore
    # clone.sh filters the firmware line out of the source vmx, so it has to be set back here
    firmware = var.firmware
    # The EFI firmware of the ESXi only builds a boot order for a known guest OS: with guestOS
    # "other" it never tries the disk and stops on "No compatible bootloader found". The OVA import
    # leaves every template on "other", so each clone has to be given a real guest OS here. These
    # are vmx spellings (hyphen), not vSphere API ids, and they have to be ids the ESXi itself
    # knows: an unknown one still boots but hostd reports the VM as otherGuest. ESXi 7.0.3 stops at
    # debian11-64, which is close enough for a Debian-based VyOS.
    guest_os  = local.guest_os
    cpus      = var.cpus
    memory    = var.memory
    nics      = local.nics
    nic_type  = var.nic_type
    guestinfo = local.guestinfo
  })

  # The lines clone.sh appends to the template's vmx, for a clone made without SSH (by hand in the
  # ESXi host client, from the vmx written by Terraform/scripts/gen_vmx.py). Keep it in step with clone.sh.tftpl
  vmx = merge(
    {
      displayName      = var.name
      firmware         = var.firmware
      nvram            = "${var.name}.nvram"
      numvcpus         = tostring(var.cpus)
      memSize          = tostring(var.memory)
      "uuid.action"    = "create"
      "msg.autoAnswer" = "TRUE"
    },
    local.guest_os == null ? {} : { guestOS = local.guest_os },
    merge([
      for index, nic in local.nics : {
        "ethernet${index}.present"     = "TRUE"
        "ethernet${index}.virtualDev"  = var.nic_type
        "ethernet${index}.networkName" = nic.network
        "ethernet${index}.addressType" = nic.mac == null ? "generated" : "static"
        "ethernet${index}.address"     = nic.mac
      }
    ]...),
    { for key, value in local.guestinfo : "guestinfo.${key}" => value },
  )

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
    when       = destroy
    on_failure = continue
    inline     = [nonsensitive(self.input.destroy)]
  }
}
