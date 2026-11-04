# Installe les VMware Tools (VMware uniquement).
# Packer uploade l'ISO dans C:\Windows\Temp\windows.iso (tools_upload_flavor = "windows").
# Les Tools sont necessaires pour :
#   - le datasource guestinfo de Cloudbase-Init (terraform provider esxi -> guestinfo.userdata)
#   - le pilote vmxnet3 / pvscsi a utiliser une fois la VM deployee sur ESXi
$ErrorActionPreference = 'Stop'
$iso = 'C:\Windows\Temp\windows.iso'

if (-not (Test-Path $iso)) {
    Write-Warning "ISO VMware Tools absente ($iso) : installation ignoree."
    exit 0
}

$image  = Mount-DiskImage -ImagePath $iso -PassThru
$letter = ($image | Get-Volume).DriveLetter
if (-not $letter) { throw "Impossible de monter l'ISO VMware Tools" }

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
    Dismount-DiskImage -ImagePath $iso | Out-Null
    Remove-Item $iso -Force -ErrorAction SilentlyContinue
}

Set-Service -Name 'VMTools' -StartupType Automatic -ErrorAction SilentlyContinue
Write-Output 'VMware Tools installes.'
exit 0
