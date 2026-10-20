Invoke-WebRequest -Uri "https://cloudbase.it/downloads/CloudbaseInitSetup_x64.msi" -OutFile "$env:TEMP\CloudbaseInitSetup_x64.msi"
Start-Process msiexec.exe -ArgumentList '/i', "$env:TEMP\CloudbaseInitSetup_x64.msi", '/qn', '/l*v', "$env:TEMP\cloudbase-init-install.log" -Wait
Set-Service -Name "cloudbase-init" -StartupType Automatic
Stop-Service -Name "cloudbase-init" -ErrorAction SilentlyContinue