build {
  sources = ["source.proxmox-iso.base-windows"]

  # Install updates
  # provisioner "windows-update" {
  #   search_criteria = "IsInstalled=0"
  #   filters = [
  #     "exclude:$_.Title -like '*Preview*'",
  #     "include:$true",
  #   ]
  #   update_limit = 25
  # }

  provisioner "powershell" {
    scripts = var.provisioning_scripts
  }

  provisioner "file" {
    source= var.cloud_init_conf
    destination="C:\\Program Files\\Cloudbase Solutions\\Cloudbase-Init\\conf\\cloudbase-init.conf"
  } 

  provisioner "powershell" {
    inline = [
      "$proc = Start-Process -FilePath 'C:\\Windows\\System32\\Sysprep\\sysprep.exe' -ArgumentList '/generalize /oobe /mode:vm /quit /quiet /unattend:C:\\sysprep-unattend.xml' -Wait -PassThru",
      "if ($proc.ExitCode -ne 0) { Write-Error 'Sysprep a echoue !'; exit $proc.ExitCode }",
      "Write-Output 'Sysprep complete — Packer will now stop and convert to template.'",
      "exit 0"
    ]
  }
}