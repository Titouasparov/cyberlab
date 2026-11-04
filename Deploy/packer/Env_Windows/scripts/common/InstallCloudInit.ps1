$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue' 
$msi = "$env:TEMP\CloudbaseInitSetup_x64.msi"
$log = "$env:TEMP\cloudbase-init-install.log"

Invoke-WebRequest -Uri "https://cloudbase.it/downloads/CloudbaseInitSetup_x64.msi" -OutFile $msi -UseBasicParsing

# 1618 = another installation is already in progress, wait and retry
for ($i = 1; $i -le 10; $i++) {
    $proc = Start-Process msiexec.exe -ArgumentList '/i', "`"$msi`"", '/qn', '/norestart', '/l*v', "`"$log`"" -Wait -PassThru
    if ($proc.ExitCode -ne 1618) { break }
    Write-Output "Windows installer busy, retrying ($i/10)..."
    Start-Sleep -Seconds 30
}

if ($proc.ExitCode -notin 0, 3010) {
    if (Test-Path $log) { Get-Content $log -Tail 40 | Write-Output }
    throw "Installation de Cloudbase-Init en echec (code $($proc.ExitCode)), log : $log"
}

Set-Service -Name "cloudbase-init" -StartupType Automatic
Stop-Service -Name "cloudbase-init" -ErrorAction SilentlyContinue
Write-Output 'Cloudbase-Init installe.'
exit 0
