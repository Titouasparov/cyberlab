function Set-WeakPasswordPolicy {
    param(
        [int]$MinPasswordLength = 1,
        [int]$PasswordHistoryCount = 0,
        [int]$MaxPasswordAgeDays = 0,
        [int]$MinPasswordAgeDays = 0,
        [switch]$DisableComplexity,
        [switch]$DisableLockout
    )

    $domainDN = getDomainDN

    Write-Host "Weakening default domain password policy on $domainDN ..." -ForegroundColor Cyan

    try {
        $params = @{
            Identity                 = $domainDN
            MinPasswordLength        = $MinPasswordLength
            PasswordHistoryCount     = $PasswordHistoryCount
            MaxPasswordAge           = ([TimeSpan]::FromDays($MaxPasswordAgeDays))
            MinPasswordAge           = ([TimeSpan]::FromDays($MinPasswordAgeDays))
            ComplexityEnabled        = -not $DisableComplexity
            ErrorAction               = "Stop"
        }

        Set-ADDefaultDomainPasswordPolicy @params

        if ($DisableLockout) {
            Set-ADDefaultDomainPasswordPolicy -Identity $domainDN -LockoutThreshold 0 -ErrorAction Stop
        }

        Write-Host "Password policy updated successfully." -ForegroundColor Green
        Get-ADDefaultDomainPasswordPolicy -Identity $domainDN
    }
    catch {
        Write-Error "Failed to update password policy : $_"
    }
}

function addUserAccountControl([string]$samaccountName, [string]$uacHex) {
    try {
        $user = Get-ADUser -Identity $samaccountName -Properties userAccountControl
        
        $uacInt32 = $user.userAccountControl
        $flagToAdd = [Convert]::ToInt32($uacHex, 16)
        $newUac = $uacInt32 -bor $flagToAdd
        
        Set-ADUser -Identity $samaccountName -Replace @{userAccountControl = $newUac}
        Write-Host "Success: Added flag $uacHex to $samaccountName" -ForegroundColor Green
    }
    catch {
        Write-Error "Error adding UAC to '$samaccountName' : $($_.Exception.Message)"
    }
}

function removeUserAccountControl([string]$samaccountName, [string]$uacHex) {
    try {
        $user = Get-ADUser -Identity $samaccountName -Properties userAccountControl
        
        $uacInt32 = $user.userAccountControl
        $flagToRemove = [Convert]::ToInt32($uacHex, 16)
        
        $newUac = $uacInt32 -band (-bnot $flagToRemove)
        
        Set-ADUser -Identity $samaccountName -Replace @{userAccountControl = $newUac}
        Write-Host "Success: Removed flag $uacHex from $samaccountName" -ForegroundColor Green
    }
    catch {
        Write-Error "Error removing UAC from '$samaccountName' : $($_.Exception.Message)"
    }
}

function addAcl {
    param(
        [Parameter(Mandatory=$true)]
        [String]$DistinguishedName,

        [Parameter(Mandatory=$true)]
        [Acl]$AclRule
    )

    # 1. Verify target object existence
    if (-not (Get-ADObject -Identity $DistinguishedName -ErrorAction SilentlyContinue)) {
        Write-Warning "Failed: The target object '$DistinguishedName' does not exist in AD."
        return
    }

    # 2. Verify the Trustee (user/group)
    try {
        $identity = [System.Security.Principal.NTAccount]::new($AclRule.trustee)
        $sid = $identity.Translate([System.Security.Principal.SecurityIdentifier])
    }
    catch {
        Write-Warning "Failed: The identity (Trustee) '$($AclRule.trustee)' could not be resolved or does not exist."
        return
    }

    try {
        $nativeAclType = [System.Security.AccessControl.AccessControlType]$AclRule.type
        $adRights = [System.DirectoryServices.ActiveDirectoryRights]$AclRule.right
        $objectGUID = resolveGUID $AclRule.objectType

        # Apply the ACL
        $adPath = "AD:\$DistinguishedName"
        $currentAcl = Get-Acl -Path $adPath

        $accessRule = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
            $sid,
            $adRights,
            $nativeAclType,
            $objectGUID
        )

        # Check if the ace is in the acl: explicit ACEs only, trustees compared by SID
        $alreadyExists = $false
        foreach ($rule in $currentAcl.GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier])) {
            if ($rule.IdentityReference -eq $sid -and
                $rule.ActiveDirectoryRights -eq $adRights -and
                $rule.AccessControlType -eq $nativeAclType -and
                $rule.ObjectType -eq $objectGUID) {

                $alreadyExists = $true
                break
            }
        }
        if (-not $alreadyExists){
            $currentAcl.AddAccessRule($accessRule)
            Set-Acl -Path $adPath -AclObject $currentAcl
            Write-Host "Success: The ACL ($nativeAclType $adRights) has been added to $($AclRule.trustee) for $DistinguishedName" -ForegroundColor Green
        }
       
    }
    catch {
        Write-Error "Error when adding ACL on '$DistinguishedName': $($_.Exception.Message)"
    }
}

function removeAcl {
    param(
        [Parameter(Mandatory=$true)]
        [String]$DistinguishedName,

        [Parameter(Mandatory=$true)]
        [Acl]$AclRule
    )

    try {
        $adPath = "AD:\$DistinguishedName"
        
        $currentAcl = Get-Acl -Path $adPath

        $sid = ([System.Security.Principal.NTAccount]::new($AclRule.trustee)).Translate([System.Security.Principal.SecurityIdentifier])
        $nativeAclType = [System.Security.AccessControl.AccessControlType]$AclRule.type
        $adRights = [System.DirectoryServices.ActiveDirectoryRights]$AclRule.right
        $objectGUID = resolveGUID $AclRule.objectType

        $accessRule = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
            $sid,
            $adRights,
            $nativeAclType,
            $objectGUID
        )

        # Removes exactly this ACE (same rights, same object type); false if it is not there
        if (-not $currentAcl.RemoveAccessRule($accessRule)) {
            Write-Warning "Not found: no ACL ($($AclRule.type) $($AclRule.right)) for $($AclRule.trustee) on $DistinguishedName"
            return
        }

        Set-Acl -Path $adPath -AclObject $currentAcl

        Write-Host "Success : The ACL ($($AclRule.type) $($AclRule.right)) has been removed for $($AclRule.trustee) on $DistinguishedName" -ForegroundColor Green
    }
    catch {
        Write-Error "Error when removing ACL on '$DistinguishedName' : $_"
    }
}