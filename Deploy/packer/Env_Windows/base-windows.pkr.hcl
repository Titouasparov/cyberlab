build {
  name = "windows"
  sources = [
    "source.proxmox-iso.base-windows",
    "source.vmware-iso.base-windows",
  ]

  # Install updates
  # provisioner "windows-update" {
  #   search_criteria = "IsInstalled=0"
  #   filters = [
  #     "exclude:$_.Title -like '*Preview*'",
  #     "include:$true",
  #   ]
  #   update_limit = 25
  # }

  # provider_scripts (VMware Tools...) puis provisioning_scripts (communs)
  provisioner "powershell" {
    scripts = local.provisioning_scripts_abs
  }

  # Copy the cloud-init configuration file to the appropriate location for Cloudbase-Init (defines how cloud init should behave on the Windows VM)
  provisioner "file" {
    source      = local.cloud_init_conf_abs
    destination = "C:\\Program Files\\Cloudbase Solutions\\Cloudbase-Init\\conf\\cloudbase-init.conf"
  }

  # Breakpoint allowing for disabling tamper protection if needed
  provisioner "breakpoint" {
    disable = true # set to false to enable the breakpoint
    note = "Disable tamper protection : do it manually"
  }

  # sysprep the machine to prepare it for templating (ie removing the SID and other unique identifiers)
  # Proxmox : sysprep here then packer will stop and convert to template
  provisioner "powershell" {
    only = ["proxmox-iso.base-windows"]
    inline = [
      "$proc = Start-Process -FilePath 'C:\\Windows\\System32\\Sysprep\\sysprep.exe' -ArgumentList '/generalize /oobe /mode:vm /quit /quiet /unattend:C:\\sysprep-unattend.xml' -Wait -PassThru",
      "if ($proc.ExitCode -ne 0) { Write-Error 'Sysprep a echoue !'; exit $proc.ExitCode }",
      "Write-Output 'Sysprep complete — Packer will now stop and convert to template.'",
      "exit 0"
    ]
  }

  # VMware: drop all files except the OVA in the output directory
  post-processor "shell-local" {
    only   = ["vmware-iso.base-windows"]
    inline = ["find '${path.root}/output/${var.template_name}' -mindepth 1 -maxdepth 1 ! -name '*.ova' -exec rm -rf {} +"]
  }
}
