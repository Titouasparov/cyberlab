#This script run when the host first boots to enable winrm and install the drivers if needed
# 1. Configurer le réseau pour WinRM
Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private

# 2. Activer et autoriser WinRM pour Packer
Enable-PSRemoting -Force
Set-Item WSMan:\localhost\Service\AllowUnencrypted -Value $true
Set-Item WSMan:\localhost\Service\Auth\Basic -Value $true
Set-Service WinRM -StartupType Automatic
Start-Service WinRM

# 3. Install virtio drivers to enable qemu
foreach ($letter in "D","E","F","G","H","I") {
    $guestTools = "${letter}:\virtio-win-guest-tools.exe"
    
    if (Test-Path $guestTools) {        
        Start-Process -FilePath $guestTools -ArgumentList "/quiet /norestart" -Wait
        
        break 
    }
}

#4. Copy the sysrep unattend file
$unattendVol = Get-Volume |
    Where-Object FileSystemLabel -eq 'UNATTEND' |
    Select-Object -First 1

if (-not $unattendVol) {
    throw "Volume UNATTEND not found"
}

$driveLetter = "$($unattendVol.DriveLetter)"

Copy-Item `
    "${driveLetter}:\sysprep-unattend.xml" `
    "C:\sysprep-unattend.xml" `
    -Force