# esxi_guest.clone_from_vm runs ovftool on the Terraform host, so each clone would go down from and back
# up to the ESXi. Here the disks are copied by vmkfstools on the ESXi itself, over SSH.
# A change of CPU, memory, NIC or guestinfo replaces the VM.

locals {
  windows_user_data = var.os != "windows" ? null : templatefile("${path.module}/../../../lab-config/cloud-init/windows-user-data.ps1.tftpl", {
    hostname = var.hostname
    script_contents = [
      templatefile("${path.module}/templates/windows-network.ps1.tftpl", {
        nics    = var.nics
        gateway = var.gateway
        dns     = var.dns
      })
    ]
  })

  user_data = {
    vyos = var.os != "vyos" ? null : templatefile("${path.module}/../../../lab-config/cloud-init/vyos-user-data.yaml.tftpl", {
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
        version = 2
        ethernets = {
          # Without match, netplan takes the key for the name of the interface (ens160 on vmxnet3).
          # Only the main interface, the others are up to Ansible: e* would also match them
          main = {
            match       = { name = "e*" }
            addresses   = [var.nics[0].address]
            nameservers = { addresses = var.dns }
            routes      = [{ to = "default", via = var.gateway }]
          }
        }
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
    # Same as the packer builds. The OVA says efi, but the imported templates end up in bios
    firmware = var.os == "vyos" ? "bios" : "efi"
    # The import also turns the guest OS of the Linux template into "other": with it, Ubuntu stops
    # at the EFI boot manager or comes up without its cloud-init config
    guest_os  = var.os == "linux" ? "ubuntu-64" : null
    cpus      = var.cpus
    memory    = var.memory
    nics      = var.nics
    nic_type  = var.nic_type
    guestinfo = local.guestinfo
  })
}

resource "terraform_data" "vm" {
  triggers_replace = sha256(local.clone_script)

  # Only self is available at destroy time
  input = {
    name      = var.name
    datastore = var.datastore
    ssh       = "${var.ssh_user}@${var.esxi_host}"
    password  = var.ssh_password
    script    = "${path.module}/scripts/destroy.sh"
    askpass   = "${path.module}/scripts/askpass.sh"
  }

  # The environment is not logged, unlike the command. nonsensitive() because Terraform would also hide
  # the output of the script, which is needed to debug a failed clone and never prints guestinfo.
  # ssh tries the keys first, then asks askpass.sh for the password
  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = "printf '%s' \"$CLONE_SCRIPT\" | ssh -o StrictHostKeyChecking=accept-new \"$ESXI_SSH\" sh -s"
    environment = {
      CLONE_SCRIPT        = nonsensitive(local.clone_script)
      ESXI_SSH            = nonsensitive("${var.ssh_user}@${var.esxi_host}")
      ESXI_PASSWORD       = nonsensitive(var.ssh_password)
      SSH_ASKPASS         = "${path.module}/scripts/askpass.sh"
      SSH_ASKPASS_REQUIRE = "force"
    }
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["bash", "-c"]
    command     = "ssh -o StrictHostKeyChecking=accept-new '${self.input.ssh}' sh -s -- '${self.input.name}' '${self.input.datastore}' < '${self.input.script}'"
    environment = {
      ESXI_PASSWORD       = self.input.password
      SSH_ASKPASS         = self.input.askpass
      SSH_ASKPASS_REQUIRE = "force"
    }
  }
}
