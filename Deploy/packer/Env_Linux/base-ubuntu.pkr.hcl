build {
name = "ubuntu-server"
  sources = ["source.proxmox-iso.base-linux"]

  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Attente cloud-init...'; sleep 2; done"
    ]
  }


  # Cleaning
  provisioner "shell" {
    execute_command = "echo 'ubuntu' | sudo -S bash -c '{{ .Vars }} {{ .Path }}'"
    inline = [
      # Let cloud-init reconfigure the network on first boot
      "rm -f /etc/cloud/cloud.cfg.d/subiquity-disable-cloudinit-networking.cfg",
      "rm -f /etc/cloud/cloud.cfg.d/99-installer.cfg",
      "rm -f /etc/netplan/00-installer-config.yaml /etc/netplan/50-cloud-init.yaml",

      # SSH host keys regeneration
      "rm -f /etc/ssh/ssh_host_*",
      "cat > /etc/systemd/system/regen-ssh-keys.service <<'EOF'\n[Unit]\nDescription=Regenerate SSH host keys\nBefore=ssh.service\nConditionPathExists=!/etc/ssh/ssh_host_ed25519_key\n\n[Service]\nType=oneshot\nExecStart=/usr/bin/ssh-keygen -A\n\n[Install]\nWantedBy=multi-user.target\nEOF",
      "systemctl enable regen-ssh-keys.service",

      # Reset cloud-init et machine-id
      "cloud-init clean --logs --seed",
      "truncate -s 0 /etc/machine-id",
    #   "rm -f /var/lib/dbus/machine-id",
    #   "ln -sf /etc/machine-id /var/lib/dbus/machine-id",

      # Clean up
      "apt-get clean",
      "rm -rf /var/lib/apt/lists/*",
      "rm -f /home/ubuntu/.bash_history /root/.bash_history",
      "sync"
    ]
  }
}