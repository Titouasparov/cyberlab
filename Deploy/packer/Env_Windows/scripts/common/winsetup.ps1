#This script run when the host first boots to enable winrm and install the drivers if needed
# 1. Install the virtio guest tools: Packer finds the IP of the VM through the QEMU agent on Proxmox
foreach ($letter in "D","E","F","G","H","I") {
    $guestTools = "${letter}:\virtio-win-guest-tools.exe"
    
    if (Test-Path $guestTools) {        
        Start-Process -FilePath $guestTools -ArgumentList "/quiet /norestart" -Wait
        
        break 
    }
}

# 2. Enable WinRM on any network profile
Enable-PSRemoting -Force -SkipNetworkProfileCheck
Get-NetFirewallRule -Name 'WINRM-HTTP-In-TCP*' | Set-NetFirewallRule -Enabled True -RemoteAddress Any
# Packer does not encrypt its WinRM messages over HTTP, even with NTLM.
# Set in the registry because Set-Item does not apply it while the network is Public
Set-ItemProperty HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WSMAN\Service -Name allow_unencrypted -Value 1 -Type DWord
Restart-Service WinRM

#3. Copy the sysrep unattend file for later use with terraform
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