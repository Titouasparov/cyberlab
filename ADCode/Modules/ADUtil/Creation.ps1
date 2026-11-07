function AddADGroup{
    param(
        [Parameter(Mandatory=$true)]$groupObject
    )   
    
    try {
        $params = @{ Name = $groupObject.name; GroupScope = "Global"; ErrorAction = "Stop" }
        if (-Not [string]::IsNullOrWhiteSpace($groupObject.OU)) {
            $params["Path"] = buildOUPath $groupObject.OU
        }
        New-ADGroup @params
    }
    catch {
        if ($_.FullyQualifiedErrorId -match "ActiveDirectoryServer:1318") {
            Write-Warning "The group '$($groupObject.name)' already exists."
        }
        else {
            Write-Error "Error when creating group '$($groupObject.name)' : $_"
        }
    } 
    
    $validMembers = @()

    foreach ($member in $groupObject.members) {
        $userExists = Get-ADUser -Filter "sAMAccountName -eq '$member'" -ErrorAction SilentlyContinue
        
        if ($userExists) {
            $validMembers += $member
        } else {
            Write-Warning "The user '$member' does not exist and could not be added to the group $($groupObject.name)."
        }
    }
    
    if ($validMembers.Count -gt 0) {
        try {
            Add-ADGroupMember -Identity $groupObject.name -Members $validMembers -ErrorAction Stop
        }
        catch {
            Write-Warning "Some members are already in the group '$($groupObject.name)' or an error occurred."
        }
    }
}

function AddOU{
    param(
        [parameter(Mandatory=$true)] [String] $OU
    )

    $ouParts = $OU -Split "/"
    $currentPath = ""

    foreach ($part in $ouParts){
        $fullPath = if ($currentPath -eq "") { $part } else { "$currentPath/$part" }

        if (-Not (doesOuExist $fullPath)){
            $parentDN = buildOUPath $currentPath
            New-ADOrganizationalUnit -Name $part -Path $parentDN
        }

        $currentPath = $fullPath
    }
}

function AddADUser{
    param(
        [parameter(Mandatory=$true)] [User] $user
    )

    $samAccountName = $user.get_sAMAccountName()
    $principalName = $samAccountName

    $params = @{
        Name              = "$($user.firstName) $($user.lastName)"
        GivenName         = $user.firstName
        Surname           = $user.lastName
        SamAccountName    = $samAccountName
        UserPrincipalName = "$($principalName)@$($Global:Domain)"
        AccountPassword   = $user.password
        PassThru          = $true
        ErrorAction       = "Stop"
    }

    if (-Not [string]::IsNullOrWhiteSpace($user.OU)) {
        $params["Path"] = buildOUPath $user.OU
    }

    try {
        New-ADUser @params | Enable-ADAccount
        addUserAccountControl $samAccountName $user.userAccountControl
    }
    catch {
        if ($_.FullyQualifiedErrorId -match "ActiveDirectoryServer:1316") {
            Write-Warning "The user '$samAccountName' already exists."
        }
        else {
            Write-Error "Error when creating user '$samAccountName' : $_"
        }
    }
}

