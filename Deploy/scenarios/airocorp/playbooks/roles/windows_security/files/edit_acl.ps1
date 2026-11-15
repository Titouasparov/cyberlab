# Adds (state present) or removes (state absent) one explicit ACE on an AD object.
# Run on a DC by edit_acls.yml through ansible.windows.win_powershell, which fills $Ansible.
# Idempotent: an ACE is compared on trustee SID, rights, type, object type, inheritance and
# inherited object type. Only explicit ACEs are looked at, inherited ones are left alone.
[CmdletBinding()]
param(
    # DN, or sAMAccountName of a user, group or computer (the trailing $ may be left out)
    [Parameter(Mandatory = $true)][string]$Target,
    # sAMAccountName, DN, or a well-known account (Everyone, NT AUTHORITY\Authenticated Users)
    [Parameter(Mandatory = $true)][string]$Trustee,
    # ActiveDirectoryRights: GenericAll, GenericWrite, WriteDacl, WriteOwner, WriteProperty,
    # ExtendedRight, Self, CreateChild...
    [Parameter(Mandatory = $true)][string[]]$Rights,
    [ValidateSet('Allow', 'Deny')][string]$Type = 'Allow',
    # lDAPDisplayName of an attribute or class (member, servicePrincipalName, user...), name or
    # displayName of an extended right (User-Force-Change-Password, DS-Replication-Get-Changes...)
    # Empty: every attribute / every right
    [string]$ObjectType = '',
    # ActiveDirectorySecurityInheritance: None, All, Descendents, SelfAndChildren, Children
    [string]$Inheritance = 'None',
    # Class the ACE applies to when inherited (user, group, computer...). Empty: every class
    [string]$InheritedObjectType = '',
    [ValidateSet('present', 'absent')][string]$State = 'present'
)

$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
$Ansible.Changed = $false

function Find-ADIdentity([string]$Identity) {
    if ($Identity -match '^[A-Za-z]+=') {
        return Get-ADObject -Identity $Identity -Properties objectSid
    }
    $sam = $Identity.Split('\')[-1]
    Get-ADObject -LDAPFilter "(|(sAMAccountName=$sam)(sAMAccountName=$sam`$))" -Properties objectSid |
        Select-Object -First 1
}

function Resolve-Guid([string]$Name) {
    if (-not $Name) { return [guid]::Empty }
    $guid = [guid]::Empty
    if ([guid]::TryParse($Name, [ref]$guid)) { return $guid }

    $rootDse = Get-ADRootDSE
    $schema = Get-ADObject -SearchBase $rootDse.schemaNamingContext -LDAPFilter "(lDAPDisplayName=$Name)" `
        -Properties schemaIDGUID | Select-Object -First 1
    if ($schema) { return [guid]::new([byte[]]$schema.schemaIDGUID) }

    $right = Get-ADObject -SearchBase "CN=Extended-Rights,$($rootDse.configurationNamingContext)" `
        -LDAPFilter "(|(name=$Name)(displayName=$Name))" -Properties rightsGuid | Select-Object -First 1
    if ($right) { return [guid]$right.rightsGuid }

    throw "'$Name' is neither a schema attribute/class nor an extended right"
}

# Target
$targetObject = Find-ADIdentity $Target
if (-not $targetObject) { throw "Target '$Target' not found in AD" }
$dn = $targetObject.DistinguishedName

# Trustee: an AD object, else a well-known account resolved by Windows
$trusteeObject = Find-ADIdentity $Trustee
if ($trusteeObject -and $trusteeObject.objectSid) {
    $sid = $trusteeObject.objectSid
}
else {
    try {
        $sid = ([System.Security.Principal.NTAccount]$Trustee).Translate([System.Security.Principal.SecurityIdentifier])
    }
    catch { throw "Trustee '$Trustee' could not be resolved" }
}

$rule = [System.DirectoryServices.ActiveDirectoryAccessRule]::new(
    $sid,
    [System.DirectoryServices.ActiveDirectoryRights]($Rights -join ', '),
    [System.Security.AccessControl.AccessControlType]$Type,
    (Resolve-Guid $ObjectType),
    [System.DirectoryServices.ActiveDirectorySecurityInheritance]$Inheritance,
    (Resolve-Guid $InheritedObjectType)
)

$path = "AD:\$dn"
$acl = Get-Acl -Path $path
$matching = @($acl.GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) | Where-Object {
        $_.IdentityReference -eq $sid -and
        $_.ActiveDirectoryRights -eq $rule.ActiveDirectoryRights -and
        $_.AccessControlType -eq $rule.AccessControlType -and
        $_.ObjectType -eq $rule.ObjectType -and
        $_.InheritanceType -eq $rule.InheritanceType -and
        $_.InheritedObjectType -eq $rule.InheritedObjectType
    })

if ($State -eq 'present' -and $matching.Count -eq 0) {
    $acl.AddAccessRule($rule)
    $Ansible.Changed = $true
}
elseif ($State -eq 'absent' -and $matching.Count -gt 0) {
    foreach ($ace in $matching) { $acl.RemoveAccessRuleSpecific($ace) }
    $Ansible.Changed = $true
}

if ($Ansible.Changed -and -not $Ansible.CheckMode) {
    Set-Acl -Path $path -AclObject $acl
}

$Ansible.Result = @{
    target      = $dn
    trustee_sid = $sid.Value
    rights      = $rule.ActiveDirectoryRights.ToString()
    object_type = $rule.ObjectType.ToString()
}
