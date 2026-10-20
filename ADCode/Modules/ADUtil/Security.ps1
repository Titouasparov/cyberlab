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
        $null = $identity.Translate([System.Security.Principal.SecurityIdentifier])
    }
    catch {
        Write-Warning "Failed: The identity (Trustee) '$($AclRule.trustee)' could not be resolved or does not exist."
        return
    }

    try {
        $nativeAclType = [System.Security.AccessControl.AccessControlType]$AclRule.type
        $adRights = [System.DirectoryServices.ActiveDirectoryRights]$AclRule.right

        # Apply the ACL
        $adPath = "AD:\$DistinguishedName"
        $currentAcl = Get-Acl -Path $adPath

        $accessRule = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
            $identity, 
            $adRights, 
            $nativeAclType
        )

        # Check if the ace is in the acl
        $alreadyExists = $false
        foreach ($rule in $currentAcl.Access) {
            $ruleUserName = $rule.IdentityReference.Value.Split('\')[-1]
            if ($ruleUserName -eq $identity.Value -and 
                $rule.ActiveDirectoryRights -match $adRights -and 
                $rule.AccessControlType -eq $nativeAclType) {
                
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

        $identity = [System.Security.Principal.NTAccount]::new($AclRule.trustee)
        $nativeAclType = [System.Security.AccessControl.AccessControlType]::$($AclRule.type.ToString())
        
        $adRights = [System.DirectoryServices.ActiveDirectoryRights]::$($AclRule.right)

        $accessRule = New-Object System.DirectoryServices.ActiveDirectoryAccessRule(
            $identity, 
            $adRights, 
            $nativeAclType
        )

        $null = $currentAcl.RemoveAccessRule($accessRule)
        
        Set-Acl -Path $adPath -AclObject $currentAcl

        Write-Host "Success : The ACL ($($AclRule.type) $($AclRule.right)) has been removed for $($AclRule.trustee) on $DistinguishedName" -ForegroundColor Green
    }
    catch {
        Write-Error "Error when removing ACL on '$DistinguishedName' : $_"
    }
}