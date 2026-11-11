# Installe les VMware Tools (VMware uniquement).
# tools_mode = "attach" : l'ISO est montee en CD-ROM (label "VMware Tools").
# tools_mode = "upload" : Packer l'a copiee dans C:\Windows\Temp\windows.iso.
# Les Tools sont necessaires pour :
#   - le datasource guestinfo de Cloudbase-Init (terraform provider esxi -> guestinfo.userdata)
#   - le pilote vmxnet3 / pvscsi a utiliser une fois la VM deployee sur ESXi
$ErrorActionPreference = 'Stop'
$iso = 'C:\Windows\Temp\windows.iso'
$mountedIso = $false

if (Test-Path $iso) {
    # mode upload
    $image  = Mount-DiskImage -ImagePath $iso -PassThru
    $letter = ($image | Get-Volume).DriveLetter
    $mountedIso = $true
} else {
    # mode attach : l'ISO Windows a aussi un setup.exe, on cible le CD des Tools
    $letter = Get-Volume |
        Where-Object { $_.DriveType -eq 'CD-ROM' -and $_.DriveLetter } |
        Where-Object { $_.FileSystemLabel -eq 'VMware Tools' -or (Test-Path "$($_.DriveLetter):\VMwareToolsUpgrader.exe") } |
        Select-Object -First 1 -ExpandProperty DriveLetter
}

if (-not $letter) {
    Write-Warning "ISO VMware Tools introuvable (ni $iso ni CD 'VMware Tools') : installation ignoree."
    exit 0
}

try {
    # Les ISO recentes (Workstation 26) ne fournissent que setup.exe, les anciennes setup64.exe
    $setup = 'setup64.exe', 'setup.exe' |
        ForEach-Object { "${letter}:\$_" } |
        Where-Object { Test-Path $_ } |
        Select-Object -First 1
    if (-not $setup) { throw "Aucun installeur VMware Tools trouve sur ${letter}:\" }

    # Installation silencieuse, sans redemarrage (Packer garde sa session WinRM)
    $proc = Start-Process -FilePath $setup `
        -ArgumentList '/S /v"/qn REBOOT=R ADDLOCAL=ALL"' -Wait -PassThru
    if ($proc.ExitCode -notin 0, 3010) {
        throw "Installation des VMware Tools en echec (code $($proc.ExitCode))"
    }
}
finally {
    if ($mountedIso) {
        Dismount-DiskImage -ImagePath $iso | Out-Null
        Remove-Item $iso -Force -ErrorAction SilentlyContinue
    }
}

Set-Service -Name 'VMTools' -StartupType Automatic -ErrorAction SilentlyContinue
Write-Output 'VMware Tools installes.'
exit 0
