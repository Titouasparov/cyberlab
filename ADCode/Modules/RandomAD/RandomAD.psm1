using module ..\ADUtil\ADUtil.psm1

$Global:Domain = "cyberlab.local"


$files = @(
    "$PSScriptRoot/Randomizer.ps1"
)

foreach ($file in $files){
    . $file
}

function New-RandomPassword {
    param([int]$Length = 12)
    $chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!#$%'
    $bytes = [byte[]]::new($Length)
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
    } finally {
        $rng.Dispose()
    }
    -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

function genUsers {
    param(
        [Parameter(Mandatory)][string[]]$userList,
        [string]$passFile,
        [string[]]$OUList
    )

    $passwordList = Get-Passwords -n $userList.Count -passFile $passFile
    $users = [System.Collections.Generic.List[Object]]::new()

    for ($i = 0; $i -lt $userList.Count; $i++) {
        $firstName, $lastName = $userList[$i] -split ' ', 2
        $password = ConvertTo-SecureString $passwordList[$i] -AsPlainText -Force
        $newUser = [User]::new($firstName, $lastName, $password)

        if ($OUList.Count -gt 0) {
            $choices = $OUList + $null
            $newUser.OU = $choices | Get-Random
        }
        $users.Add($newUser)
    }
    return $users
}

function Get-Passwords {
    param(
        [Parameter(Mandatory)][int]$n,
        [string]$passFile
    )

    $result = [System.Collections.Generic.List[string]]::new()

    if ($passFile -and (Test-Path -Path $passFile)) {
        $pool = @(Get-Content -Path $passFile | Where-Object { $_.Length -ge 7 })
        $take = [Math]::Min($n, $pool.Count)
        if ($take -gt 0) {
            $result.AddRange([string[]]@($pool | Get-Random -Count $take))
        }
    }

    $missing = $n - $result.Count
    if ($missing -gt 0) {
        if ($passFile) {
            Write-Warning "Fichier insuffisant ($($result.Count)/$n). Génération de $missing mot(s) de passe."
        }
        1..$missing | ForEach-Object { $result.Add((New-RandomPassword)) }
    }

    return $result
}

function genUsers{
    param(
        [parameter(Mandatory=$true)][String[]] $userList,
        [parameter(Mandatory=$false)][String] $passFile,
        [String[]] $OUList
    )

    $users = [System.Collections.Generic.List[Object]]::new()
    $n = $userList.Count

    $passwordList = Get-Passwords -n $n -passFile $passFile 
    $i = 0

    if ($passwordList.Count -lt $n){
        Write-Warning "The file does not countain enough passwords ($($passwordList.Count)/$n). Generating new ones..."
    }

    foreach ($userStr in $userList){
        $password = ConvertTo-SecureString $passwordList[$i] -AsPlainText -Force
        $parts = $userStr -Split " "
        $firstName = $parts[0]
        $lastName = $parts[1]

        $newUser = [User]::new($firstName, $lastName, $password)

        if ($OUList -and $OUList.Count -gt 0){
            $randomIndex = Get-Random -Minimum 0 -Maximum ($OUList.Count + 1)
            
            if ($randomIndex -eq $OUList.Count) {
                $newUser.OU = $null
            } else {
                $newUser.OU = $OUList[$randomIndex]
            }
        }

        $users.Add($newUser)
        $i += 1
    }

    return $users
}

function genGroups {
    param(
        [parameter(Mandatory=$true)][Object[]] $groupList,
        [parameter(Mandatory=$true)][Object[]] $users
    )

    $finalGroups = [System.Collections.Generic.List[Group]]::new()

    $shuffle = $users | Sort-Object { Get-Random }
    $queue = [System.Collections.Generic.Queue[Object]]::new($shuffle)

    # Only the groups that allow users share the random users. A missing allowUsers means true
    $lastAllowed = -1
    for ($i = 0; $i -lt $groupList.Count; $i++) {
        if ($groupList[$i].allowUsers -ne $false) { $lastAllowed = $i }
    }
    $allowedCount = @($groupList | Where-Object { $_.allowUsers -ne $false }).Count
    $mean = [math]::Round($users.Count / [math]::Max(1, $allowedCount))
    
    $minUsers = [math]::Max(1, $mean - [math]::Round($mean * 0.3))
    $maxUsers = $mean + [math]::Round($mean * 0.3)

    for ($i = 0; $i -lt $groupList.Count; $i++) {
        $groupName = $groupList[$i].name
        $groupOU = $groupList[$i].ou
        $groupMembers = [System.Collections.Generic.List[String]]::new()

        if ($groupList[$i].allowUsers -eq $false) {
            # No random user: members are added elsewhere, a computer for instance
        } elseif ($i -eq $lastAllowed) {
            while ($queue.Count -gt 0) {
                $user = $queue.Dequeue()
                $groupMembers.Add($user.get_sAMAccountName())
            }
        } else {
            $maxRandom = [math]::Max($minUsers + 1, $maxUsers + 1)
            $takeCount = Get-Random -Minimum $minUsers -Maximum $maxRandom
            
            while ($takeCount -gt 0 -and $queue.Count -gt 0) {
                $user = $queue.Dequeue()
                $groupMembers.Add($user.get_sAMAccountName())
                $takeCount--
            }
        }

        $group = [Group]::new($groupName, $groupMembers.ToArray())
        if (-Not [string]::IsNullOrWhiteSpace($groupOU)) { $group.OU = $groupOU.Trim() }
        $finalGroups.Add($group)
    }

    return $finalGroups
}

# Returns each OU with all its parents, parents first, without duplicates
function expandOUPaths([String[]]$paths) {
    $all = foreach ($ou in $paths) {
        if ([string]::IsNullOrWhiteSpace($ou)) { continue }
        $parts = $ou -split '/'
        for ($i = 1; $i -le $parts.Count; $i++) { $parts[0..($i - 1)] -join '/' }
    }
    $all | Select-Object -Unique
}

function genADSchema{
    param(
        [User[]]$users,
        [Group[]]$groups,
        [String[]]$OUs
    )

    $out = @{
        "users"=@()
        "groups" = @()
        "OUs" = @()
    }

    if (-Not (Test-Path "$PSScriptRoot/../../log/")){
        New-Item -Path "$PSScriptRoot/../../log/" -Name "log" -ItemType "Directory"
    }
    $out["users"] = ($users | ForEach-Object { $_.toHashtable() })
    $out["groups"] = $groups
    # Every OU the creation makes, parents included, so that undo removes them all
    $out["OUs"] = @(expandOUPaths (@($OUs) + @($users.OU) + @($groups.OU)))

    $out | ConvertTo-Json -Depth 5 | Out-File -FilePath "$PSScriptRoot/../../log/out.json"
}



function GenRandomADSchema(){
    param(
    [Object[]]$groupList,
    [Object[]]$OUList,
    [String] $passFile,
    [int] $userNumber = 150

    )
    $userList = fetchRandomNames -userNumber $userNumber
    # Only the OUs that accept users receive the random users
    $userOUs = @($OUList | Where-Object { $_.allowUsers } | ForEach-Object { $_.path })
    $users = genUsers -userList $userList -passFile $passFile -OUList $userOUs
    $groups = genGroups -groupList $groupList -users $users
    $allOUs = @($OUList | ForEach-Object { $_.path })
    genADSchema $users $groups $allOUs

    return [PSCustomObject]@{
        Users  = $users
        Groups = $groups
        OUs = @(expandOUPaths (@($allOUs) + @($users.OU) + @($groups.OU)))
    }
}

function GenAD {
    [CmdletBinding(DefaultParameterSetName = 'Random')]
    param(
        [Parameter(ParameterSetName = 'Random')]
        [ValidateNotNullOrEmpty()]
        [String]$groupFile = "$PSScriptRoot/../../data/groups.json",

        [Parameter(ParameterSetName = 'Random')]
        [String]$passFile,

        [Parameter(ParameterSetName = 'Random')]
        [ValidateNotNullOrEmpty()]
        [String]$OUFile = "$PSScriptRoot/../../data/OUs.json",

        [Parameter(Mandatory = $true, ParameterSetName = 'Json')]
        [ValidateScript({
            if (Test-Path -Path $_ -PathType Leaf) { $true }
            else { throw "Invalid json file: $_" }
        })]
        [String]$FromJson,

        [switch]$SchemaOnly,
        [String]$DomainName = "cyberlab.local",
        [int]$userNumber = 150
    )

    # Set the global domain variable if set
    if ($DomainName) {
        $Global:Domain = $DomainName
    }

    # if a json data file is provided, use it to generate the schema, otherwise generate random data
    if ($PSCmdlet.ParameterSetName -eq 'Json') {
        $data = Get-Content -Path $FromJson -Raw | ConvertFrom-Json
    }
    else { # else we generate random data
        foreach ($f in $groupFile, $passFile, $OUFile) { # Check if the files exist if they are provided
            if ($f -and (-not (Test-Path -Path $f -PathType Leaf))) {
                Write-Error "File not found: $f"
                return
            }
        }

        $groupList = (Get-Content -Path $groupFile -Raw -Encoding UTF8 | ConvertFrom-Json).groups
        $OUList    = (Get-Content -Path $OUFile -Raw -Encoding UTF8 | ConvertFrom-Json).OUs
        $data = GenRandomADSchema -groupList $groupList -OUList $OUList -passFile $passFile -userNumber $userNumber # Generate random data
    }

    if ($SchemaOnly) {
        return
    }

    Set-WeakPasswordPolicy -MinPasswordLength 1 -DisableComplexity -DisableLockout # Set weak password policy to allow for simple passwords

    # Create users, groups and OUs objects 
    $users = $data.Users.ForEach({
        $first, $last = splitFullName $_.name
        $password = ConvertTo-SecureString $_.password -AsPlainText -Force
        
        [Acl[]]$acls = @()
        if ($null -ne $_.acls) {
            $acls = $_.acls.ForEach({[Acl]::new($_[0], $_[1], $_[2])})
        }
        $user = [User]::new($first, $last, $password,$acls)
        $user.OU = $_.OU
        if (-not [String]::IsNullOrEmpty($_.userAccountControl)){$user.userAccountControl = $_.userAccountControl}
        $user
    })
    $groups = $data.groups
    # Same list as the json, so that an OU created here is also removed by undo
    $OUs = @(expandOUPaths (@($data.OUs) + @($data.users.OU) + @($data.groups.OU)))


    # Creating OUs
    Write-Host "Creating OUs..." -ForegroundColor Cyan
    $OUs.foreach({AddOU -OU $_})

    # Creating users
    Write-Host "Creating $($users.Count) users..." -ForegroundColor Cyan
    $users.ForEach({AddADUser $_})


    # Creating groups
    $groups = $groups.ForEach({
        [Acl[]]$acls = @()
        if ($null -ne $_.acls) {
            $acls = $_.acls.ForEach({[Acl]::new($_[0], $_[1], $_[2])})
        }
        $group = [Group]::new($_.name,$_.members,$acls)
        $group.OU = $_.OU
        $group
    })
    Write-Host "Creating $($groups.Count) groups..." -ForegroundColor Cyan
    $groups.ForEach({ AddADGroup $_ })

    # Add ACLs
    # For users
    Write-Host "Applying ACLs..." -ForegroundColor Cyan
    $users.ForEach({
        $currentUser = $_
        if ($currentUser.Acls.Count -gt 0){
            $dn = getObjectDn -User $currentUser
            foreach($acl in $currentUser.acls){
                AddAcl $dn $acl
            }
        }
    })

    # For Groups
    $groups.ForEach({
        $currentGroup = $_
        if ($currentGroup.Acls.Count -gt 0){
            $dn = getObjectDn -Group $currentGroup
            foreach($acl in $currentGroup.acls){
                AddAcl $dn $acl
            }
        }
    })


    Write-Host "Success !" -ForegroundColor Green
}
