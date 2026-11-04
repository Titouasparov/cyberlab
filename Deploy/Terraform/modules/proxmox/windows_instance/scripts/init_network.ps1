# Ansible comes from the admin VPN, outside the local subnet: on a Public network the WinRM rule only
# accepts the local subnet, and the profile may still be Public when Ansible connects
Get-NetFirewallRule -Name 'WINRM-HTTP-In-TCP*' | Set-NetFirewallRule -RemoteAddress Any

$taskName = "SetNetworkPrivate"

$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -Command `"Set-NetConnectionProfile -InterfaceAlias 'Ethernet' -NetworkCategory Private`""
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -Action $action -Trigger $trigger -Principal $principal -TaskName $taskName