function removeUsers {
    param(
        [Parameter(Mandatory=$true)]
        [String[]]$users
    )
    
    $samList = $users | ForEach-Object {
        ConvertTo-SamAccountName $_
    }

    foreach ($sam in $samList) {
        $sam = $sam.Trim()
        if ([string]::IsNullOrWhiteSpace($sam)) { continue }

        Write-Host "Deletion of user: $sam" -ForegroundColor Yellow
        try {
            Remove-ADUser -Identity $sam -Confirm:$false -ErrorAction SilentlyContinue
        }
        catch{
            Write-Warning "User $sam not found"
        }
        
    }
    
    Write-Host "User deletion complete." -ForegroundColor Green
}

function undo(){
    param(
        [Parameter(Mandatory=$true)][string]$jsonOutput
    )
    $users = getUsersFromFile $jsonOutput
    $groups = getGroupsFromFile $jsonOutput
    $OUs = getOUsFromFile $jsonOutput

    removeUsers $users
    removeGroups $groups
    removeOUs $OUs
}

function removeGroups {
    param(
        [Parameter(Mandatory=$true)]
        [String[]]$groupNameList
    )

    foreach ($group in $groupNameList) {
        $group = $group.Trim()
        if ([string]::IsNullOrWhiteSpace($group)) { continue }

        try {
            $adGroup = Get-ADGroup -Identity $group -ErrorAction Stop
            
            Write-Host "Deleting group : $group" -ForegroundColor Yellow
            Remove-ADGroup -Identity $adGroup -Confirm:$false -ErrorAction Stop
        }
        catch {
            Write-Host "Skipped : Group '$group' does not exist in AD." -ForegroundColor DarkGray
        }
    }
    
    Write-Host "Group deletion complete." -ForegroundColor Green
}

function removeOUs {
    param(
        [Parameter(Mandatory=$true)]
        [String[]]$OUNameList
    )

    $allPaths = @()
    foreach ($OU in $OUNameList){
        $allPaths += $OU.Trim()
    }

    $sorted = $allPaths | Select-Object -Unique | Sort-Object { ($_ -Split "/").Count } -Descending

    foreach ($ouPath in $sorted) {
        $dn = buildOUPath $ouPath

        Write-Host "Deleting OU : $ouPath" -ForegroundColor Yellow
        try {
            Set-ADOrganizationalUnit -Identity $dn -ProtectedFromAccidentalDeletion $false -ErrorAction Stop
            Remove-ADOrganizationalUnit -Identity $dn -Confirm:$false -Recursive -ErrorAction Stop
        }
        catch {
            Write-Warning "OU '$ouPath' not found or could not be deleted."
        }
    }

    Write-Host "OU deletion complete." -ForegroundColor Green
}

