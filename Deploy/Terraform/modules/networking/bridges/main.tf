terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

resource "proxmox_network_linux_bridge" "vmbrlan" {

  node_name  = var.node_name
  name       = var.name
  address    = var.address
  vlan_aware = var.vlan_aware
}

resource "null_resource" "enable_nat" {
  count = var.snat ? 1 : 0

  depends_on = [proxmox_network_linux_bridge.vmbrlan]

  triggers = {
    always_run = timestamp()
  }

  connection {
    type        = "ssh"
    host        = var.host
    private_key = file("~/.ssh/id_ed25519")
  }

  # NAT
  provisioner "remote-exec" {
    inline = [
      "echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/99-ipforward.conf",
      "sysctl --system",
      "iptables -t nat -A POSTROUTING -s ${var.address} -o vmbr0 -j MASQUERADE || true",
      "iptables -A FORWARD -i ${var.name} -o vmbr0 -j ACCEPT || true",
      "iptables -A FORWARD -i ${var.name} -o vmbr0 -m state --state RELATED,ESTABLISHED -j ACCEPT || true",
      <<-EOT
      grep -q 'iptables.*${var.name}' /etc/network/interfaces || sed -i '/iface ${var.name} /{
        n
        /post-up/!s|^|\tpost-up iptables -t nat -A POSTROUTING -s ${var.address} -o vmbr0 -j MASQUERADE\n\tpost-up iptables -A FORWARD -i ${var.name} -o vmbr0 -j ACCEPT\n\tpost-up iptables -A FORWARD -i ${var.name} -o vmbr0 -m state --state RELATED,ESTABLISHED -j ACCEPT\n|
      }' /etc/network/interfaces
      EOT
      ,
      "sleep 2",
      "ifreload -a"
    ]
  }
}