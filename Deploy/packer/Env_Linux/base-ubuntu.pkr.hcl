build {
name = "ubuntu"
  sources = [
    "source.vmware-iso.base-linux",
    "source.proxmox-iso.base-linux"
  ]

  provisioner "shell" {
    inline = [
      "while [ ! -f /var/lib/cloud/instance/boot-finished ]; do echo 'Attente cloud-init...'; sleep 2; done"
    ]
  }


  # What this template bakes in, if anything: see var.provision_scripts
  provisioner "shell" {
    execute_command = "echo 'ubuntu' | sudo -S bash -c '{{ .Vars }} {{ .Path }}'"
    scripts         = [for script in var.provision_scripts : abspath("${path.root}/${script}")]
  }

  # Cleaning
  provisioner "shell" {
    execute_command = "echo 'ubuntu' | sudo -S bash -c '{{ .Vars }} {{ .Path }}'"
    inline = [
      # Remove installer-generated network/cloud-init config
      "rm -f /etc/cloud/cloud.cfg.d/*installer*.cfg /etc/cloud/cloud.cfg.d/subiquity-*.cfg",
      "rm -f /etc/netplan/*.yaml",

      # SSH host keys regeneration
      "rm -f /etc/ssh/ssh_host_*",
      "cat > /etc/systemd/system/regen-ssh-keys.service <<'EOF'\n[Unit]\nDescription=Regenerate SSH host keys\nBefore=ssh.service\nConditionPathExists=!/etc/ssh/ssh_host_ed25519_key\n\n[Service]\nType=oneshot\nExecStart=/usr/bin/ssh-keygen -A\n\n[Install]\nWantedBy=multi-user.target\nEOF",
      "systemctl enable regen-ssh-keys.service",

      # Reset cloud-init and machine-id
      "cloud-init clean --logs --seed --configs network",
      "truncate -s 0 /etc/machine-id",
      "rm -f /var/lib/dbus/machine-id",
      "ln -sf /etc/machine-id /var/lib/dbus/machine-id",

      # Clean up
      "apt-get clean",
      "rm -rf /var/lib/apt/lists/*",
      "rm -f /home/ubuntu/.bash_history /root/.bash_history",
      "sync"
    ]
  }

  # VMware: drop all files except the OVA in the output directory
  post-processor "shell-local" {
    only   = ["vmware-iso.base-linux"]
    inline = ["find '${path.root}/output/${var.template_name}' -mindepth 1 -maxdepth 1 ! -name '*.ova' -exec rm -rf {} +"]
  }
}
