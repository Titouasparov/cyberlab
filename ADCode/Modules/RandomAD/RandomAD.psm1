using module ..\ADUtil\ADUtil.psm1

$Global:Domain = "cyberlab.local"


$files = @(
    "$PSScriptRoot/Randomizer.ps1"
)

foreach ($file in $files){
    . $file
}

function Get-Passwords {
    param(
        [Parameter(Mandatory = $true)]
        [int]$n,

        [Parameter(Mandatory = $false)]
        [string]$passFile
    )

    if ($passFile -and (Test-Path -Path $passFile)) {
        $pool = (Get-Content -Path $passFile).Where({ $_.Length -ge 7 })
        return ($pool | Get-Random -Count $n)
    }
    else {
        $chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789!#$%'
        $generated = for ($i = 0; $i -lt $n; $i++) {
            -join ((1..12) | ForEach-Object { $chars[(Get-Random -Maximum $chars.Length)] })
        }
        return $generated
    }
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
        [parameter(Mandatory=$true)][String[]] $groupList,
        [parameter(Mandatory=$true)][Object[]] $users
    )

    $finalGroups = [System.Collections.Generic.List[Group]]::new()

    $shuffle = $users | Sort-Object { Get-Random }
    $queue = [System.Collections.Generic.Queue[Object]]::new($shuffle)

    $mean = [math]::Round($users.Count / $groupList.Count)
    
    $minUsers = [math]::Max(1, $mean - [math]::Round($mean * 0.3))
    $maxUsers = $mean + [math]::Round($mean * 0.3)

    for ($i = 0; $i -lt $groupList.Count; $i++) {
        $groupName = $groupList[$i]
        $groupMembers = [System.Collections.Generic.List[String]]::new()

        if ($i -eq $groupList.Count - 1) {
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

        $finalGroups.Add([Group]::new($groupName, $groupMembers.ToArray()))
    }

    return $finalGroups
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
    $out["OUs"] = $OUs

    $out | ConvertTo-Json -Depth 5 | Out-File -FilePath "$PSScriptRoot/../../log/out.json"
}



function GenRandomADSchema(){
    param(
    [String[]]$groupList,
    [String[]]$OUList,
    [String] $passFile,
    [int] $userNumber = 150

    )
    $userList = fetchRandomNames -userNumber $userNumber
    $users = genUsers -userList $userList -passFile $passFile -OUList $OUList
    $groups = genGroups -groupList $groupList -users $users
    genADSchema $users $groups $OUList

    return [PSCustomObject]@{
        Users  = $users
        Groups = $groups
        OU=$OUList
    }
}

function GenAD {
    [CmdletBinding(DefaultParameterSetName = 'Random')]
    param(
        [Parameter(ParameterSetName = 'Random')]
        [ValidateNotNullOrEmpty()]
        [String]$groupFile = "$PSScriptRoot/../../data/group_names.txt",

        [Parameter(ParameterSetName = 'Random')]
        [String]$passFile,

        [Parameter(ParameterSetName = 'Random')]
        [ValidateNotNullOrEmpty()]
        [String]$OUFile = "$PSScriptRoot/../../data/OUs.txt",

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

        $groupList = Get-Content -Path $groupFile
        $OUList    = Get-Content -Path $OUFile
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
        if (-not [String]::IsNullOrEmpty($_.userAccountControl)){$user.userAccountControl = $_.userAccountControl}
        $user
    })
    $groups = $data.groups
    $OUs = $data.OUs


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
        [Group]::new($_.name,$_.members,$acls)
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
