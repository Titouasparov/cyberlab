#This script run when the host first boots to enable winrm and install the drivers if needed
# 1. Install virtio drivers to enable qemu
foreach ($letter in "D","E","F","G","H","I") {
    $guestTools = "${letter}:\virtio-win-guest-tools.exe"
    
    if (Test-Path $guestTools) {        
        Start-Process -FilePath $guestTools -ArgumentList "/quiet /norestart" -Wait
        
        break 
    }
}

# 2. Configure the network to private to allow WinRM to work
for ($i = 0; $i -lt 60; $i++) {
    # Wait for the network to be connected
    $p = Get-NetConnectionProfile -ErrorAction SilentlyContinue
    if ($p -and $p.IPv4Connectivity -ne 'Disconnected') { break }
    Start-Sleep -Seconds 2
}
# The host is connected to the network, set the network category to private to allow WinRM to work
Get-NetConnectionProfile |
    Where-Object NetworkCategory -ne 'DomainAuthenticated' |
    Set-NetConnectionProfile -NetworkCategory Private

# 3. Enable WinRM
Enable-PSRemoting -Force
# Set WinRM to allow unencrypted traffic and basic authentication for packer
Set-Item WSMan:\localhost\Service\AllowUnencrypted -Value $true
Set-Item WSMan:\localhost\Service\Auth\Basic -Value $true
# Set WinRM to start automatically and start the service
Set-Service WinRM -StartupType Automatic
Start-Service WinRM

#4. Copy the sysrep unattend file for later use with terraform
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