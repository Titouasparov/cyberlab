$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'
$url = "https://download.microsoft.com/download/3/8/d/38de7036-2433-4207-8eae-06e247e17b25/SQLServer2022-x64-ENU-Dev.iso"
$dir = "C:\Install"
$iso = Join-Path $dir "SQLServer2022-x64-ENU-Dev.iso"

New-Item -ItemType Directory -Path $dir -Force | Out-Null
if (-not (Test-Path $iso)) {
    Invoke-WebRequest -Uri $url -OutFile $iso -UseBasicParsing
}
if ((Get-Item $iso).Length -lt 500MB) { throw "ISO SQL Server incomplete : $iso" }
Write-Output "ISO SQL Server telechargee : $iso"
exit 0
