# Ansible comes from the admin VPN, outside the local subnet, and the network may still be Public when
# it connects. On Windows 10, the WinRM rule of that profile is disabled by default
Get-NetFirewallRule -Name 'WINRM-HTTP-In-TCP*' | Set-NetFirewallRule -Enabled True -RemoteAddress Any

# Windows needs a moment to identify the network after the IP configuration
for ($i = 0; $i -lt 30 -and -not (Get-NetConnectionProfile -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Seconds 2 }
Get-NetConnectionProfile -ErrorAction SilentlyContinue | Set-NetConnectionProfile -NetworkCategory Private -ErrorAction SilentlyContinue

# Sets every network to private at each startup. Delayed for the same reason
$taskName = "SetNetworkPrivate"
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -Command `"Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private`""
$trigger = New-ScheduledTaskTrigger -AtStartup
$trigger.Delay = "PT1M"
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -Action $action -Trigger $trigger -Principal $principal -TaskName $taskName
