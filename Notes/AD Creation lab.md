
# Install Windows Client

1. Installed windows 11 Entreprise workstation with a local admin account (shut off internet during the installation process)
2. Optional Install vmware tools
3. Create a template
```Powershell
C:\Windows\System32\Sysprep sysprep.exe /generalize /oobe /shutdown /mode:vm
```
Added the dc to the trusted hosts

# Install Windows server

I used:
- 50 gb disk (SATA)
- 4096 bytes ram
- 2 cores

1. Used scconfig to config the windows 2022 server:

![[Pasted image 20260922232554.png]]

2. Set computer name to `DC01`
3. Assign a static ip address
4. Set the DNS to self (press 8)

We can winrm to the server by adding the server to the trusted hosts:
```Powershell
Enable-PSRemoting
Set-Item WSMan:\localhost\Client\TrustedHosts -Value '192.168.1.191' -Force
Enter-PSSession -ComputerName '192.168.1.191' -Credential Administrator
```

5. Then install the AD features + Management tools:
```Powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
```

# Promoting the server to DC

6. Import ADDSDeployment module
```bash
Import-Module ADDSDeployment
```

7. Promoting the server
```Powershell
Install-ADDSForest
```


![[Pasted image 20260922234320.png]]

After promotion the DNS address needs to be set again:

>[!WARNING] It needs to be set to the network IP address otherwise clients might not get the right value

Get the interface index:
```Powershell
Get-NetIPAddress -IPAddress 192.168.1.191
```

Change the DNS on this interface:
```Powershell
Set-DnsClientServerAddress -InterfaceIndex 6 -ServerAddresses 192.168.1.191
```

![[Pasted image 20260922235715.png]]

# Join WKS01 to the domain

1. Set the DNS
```Powershell
Get-NetIPAddress
Set-DnsClientServerAddress -ServerAddresses 192.168.1.191 -InterfaceIndex 14
```

2. Rename the pc
```Powershell
Rename-Computer -NewName WKS01 -Force -Restart
```

3. Join the domain
```Powershell
Add-Computer -DomainName "TBCorp.home" -Credential (Get-Credential) 
Restart-Computer
```

4. Enable psremoting
```Powershell
Enable-PSRemoting -Force
```

5. Move the host to the right OU
```Powershell
 Move-ADObject -Identity "CN=WKS01,CN=Computers,DC=TBCorp,DC=home" -TargetPath "ou=workstations,ou=sales,ou=departments,dc=tbcorp,dc=home"
```
# Generating random users,groups and OU

See Code folder

Sending the script on the DC
```Powershell
copy -Path ./ -ToSession $dc -Destination C:\Users\Administrator\Documents\Scripts\ -Recurse
```

Deactivate the password complexity:
```Powershell
Get-ADDefaultDomainPasswordPolicy | Set-ADDefaultDomainPasswordPolicy -ComplexityEnabled $false
```
Executing to create a random domain

# Local admin via GPO

Install remote management tool on a client machine:
```Powershell
Add-WindowsCapability -Online -Name Rsat.GroupPolicy.Management.Tools~~~~0.0.1.0
```

Create gpo
```Powershell
 New-GPO -Name "GPO_Baseline-WKS-LocalAdmin-WinRM" 
```
Create gplink for workstations
```Powershell
New-GPLink -Name "GPO_Baseline-WKS-LocalAdmin-WinRM" -Target "OU=Workstations,OU=Sales,OU=Departments,DC=TBCorp,DC=home"
```

go to Domains>TBCorp.home>GPO>chosenGPO> right click + edit > Preferences > Control Panel Setting > Local User And Groups

Enable winrm:
```
Computer Configuration
 → Policies
  → Administrative Templates
   → Windows Components
    → Windows Remote Management (WinRM)
     → WinRM Service
```
![[Pasted image 20260927160524.png]]

Start winrm automatically
![[Pasted image 20260927160717.png]]

Open firewall?


Add Help Desk group to local admin 
![[Pasted image 20260927161033.png]]


```Powershell
gpupdate /force
```

# ACLs

See https://learn.microsoft.com/en-us/dotnet/api/system.security.accesscontrol.directoryobjectsecurity?view=netframework-4.8#methods

We can manage AD acls with powershell using the above class.

1. We get the targeted object acl
```Powershell
$ACL = Get-Acl "AD:\<PATH>"
```

2. We can add an ACE using the following method
![[Pasted image 20261008005326.png]]
https://learn.microsoft.com/en-us/dotnet/api/system.security.accesscontrol.directoryobjectsecurity.addaccessrule?view=netframework-4.8#system-security-accesscontrol-directoryobjectsecurity-addaccessrule(system-security-accesscontrol-objectaccessrule)

3. We can create the ACE using one of those constructors
![[Pasted image 20261008005442.png]]

![[Pasted image 20261008005554.png]]

https://learn.microsoft.com/en-us/dotnet/api/system.directoryservices.activedirectoryaccessrule.-ctor?view=net-11.0-pp#system-directoryservices-activedirectoryaccessrule-ctor(system-security-principal-identityreference-system-directoryservices-activedirectoryrights-system-security-accesscontrol-accesscontroltype)

Identity = UPN or `<domain>\<sam>`
adRights = see https://learn.microsoft.com/en-us/dotnet/api/system.directoryservices.activedirectoryrights?view=net-11.0-pp
type = see [https://learn.microsoft.com/en-us/dotnet/api/system.directoryservices.activedirectoryrights?view=net-11.0-pp]


# TODO

ajouter NAT terraform bridge proxmox
conf firewall