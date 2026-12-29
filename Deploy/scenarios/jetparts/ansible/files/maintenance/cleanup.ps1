# JetParts - deletes the temporary files older than 7 days
$log = "C:\Maintenance\cleanup.log"

$old = Get-ChildItem "C:\Windows\Temp" -File -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) }
$old | Remove-Item -Force -ErrorAction SilentlyContinue

$line = "{0}  {1}  {2} file(s) deleted" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), (whoami), @($old).Count
Set-Content -Path $log -Value (@(Get-Content $log -Tail 200 -ErrorAction SilentlyContinue) + $line)
