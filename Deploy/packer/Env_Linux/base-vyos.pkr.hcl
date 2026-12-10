build {
  # List of sources to build the image for, if only one provider is used, use the -only flag 
  sources = [
    "source.vmware-iso.base-linux",
    "source.proxmox-iso.base-linux"
  ]
  name = "vyos"

  # # 1. Installation de VyOS sur le disque dur
  # provisioner "file" {
  #   source      = "scripts/vyos/install-image.py"
  #   destination = "/tmp/install-image.py"
  # }

  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' CLOUD_INIT='vyos' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/apt-repo-debian.sh",
  #     "scripts/vyos/apt-repo-vyos.sh",
  #     "scripts/vyos/apt-install-pexpect.sh"
  #   ]
  # }

  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/vyos-install-expect.sh"
  #   ]
  # }

  # # 2. Redémarrage pour charger le système installé sur le disque
  # provisioner "shell" {
  #   expect_disconnect = true
  #   inline = [
  #     "sudo reboot || true"
  #   ]
  # }

  # # 3. Initialisation et configuration sur le système installé
  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/init.sh",
  #     "scripts/vyos/osprep.sh",
  #     "scripts/vyos/configure.sh"
  #   ]
  # }

  # # 4. Installation des dépôts et de Cloud-Init
  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' CLOUD_INIT='vyos' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/apt-repo-debian.sh",
  #     "scripts/vyos/apt-repo-vyos.sh",
  #     "scripts/vyos/apt-install.sh"
  #   ]
  # }

  # # 5. Configuration de Cloud-Init
  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' CLOUD_INIT='vyos' CLOUD_INIT_DATASOURCE='nocloud_configdrive' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/cloud-init-debian.sh",
  #     "scripts/vyos/cloud-init-vyos.sh",
  #     "scripts/vyos/cloud-init-datasource.sh"
  #   ]
  # }

  # provisioner "file" {
  #   source      = "scripts/vyos/cleanup-vyos-configure.py"
  #   destination = "/tmp/cleanup-vyos-configure.py"
  # }

  # # 6. Nettoyage final avant la création du template Proxmox
  # provisioner "shell" {
  #   execute_command = "VYOS_RELEASE='current' {{ .Vars }} sudo -E bash '{{ .Path }}'"
  #   scripts = [
  #     "scripts/vyos/cleanup-vyos-configure.sh",
  #     "scripts/vyos/cleanup.sh"
  #   ]
  # }

  # VMware: drop all files except the OVA in the output directory
  post-processor "shell-local" {
    only   = ["vmware-iso.base-linux"]
    inline = ["find '${path.root}/output/${var.template_name}' -mindepth 1 -maxdepth 1 ! -name '*.ova' -exec rm -rf {} +"]
  }
}
