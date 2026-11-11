function getDomainDN(){
    $domainParts = $Global:Domain -Split "\."
    $domainDN = ($domainParts | ForEach-Object { "DC=$_" }) -join ","
    return $domainDN
}

function buildOUPath([string]$OUString){
    if ([string]::IsNullOrWhiteSpace($OUString)) {
        return getDomainDN
    }

    $ouParts = $OUString -Split "/"
    [array]::Reverse($ouParts)
    $ouDN = ($ouParts | ForEach-Object {"OU=$($_)"}) -join ','

    return "$ouDN,$(getDomainDN)"
}

function expandOUPaths([String[]]$paths) {
    $all = foreach ($ou in $paths) {
        if ([string]::IsNullOrWhiteSpace($ou)) { continue }
        $parts = $ou -split '/'
        for ($i = 1; $i -le $parts.Count; $i++) { $parts[0..($i - 1)] -join '/' }
    }
    $all | Select-Object -Unique
}

function getObjectDn([Parameter(ParameterSetName="User")][User]$User, [Parameter(ParameterSetName="Group")][Group]$Group) {
    
    $domainDN = getDomainDN

    if ($PSCmdlet.ParameterSetName -eq "User") {
        
        $fullName = "$($User.firstName) $($User.lastName)"
        
        if ([string]::IsNullOrWhiteSpace($User.OU)) {
            return "CN=$fullName,CN=Users,$domainDN"
        } else {
            $OUPath=buildOUPath($User.OU)
            return "CN=$fullName,$OUPath"
        }

    } 
    elseif ($PSCmdlet.ParameterSetName -eq "Group") {
        if ([string]::IsNullOrWhiteSpace($Group.OU)) {
            return "CN=$($Group.name),CN=Users,$domainDN"
        }
        return "CN=$($Group.name),$(buildOUPath $Group.OU)"
    }
}


function doesOuExist{
    param(
        [parameter(Mandatory=$true)] [String] $OUPath
    )
    $dn = buildOUPath $OUPath
    try {
        Get-ADOrganizationalUnit -Identity $dn -ErrorAction Stop | Out-Null
        return $true
    }
    catch {
        return $false
    }
}


function ConvertTo-SamAccountName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$FullName
    )

    $parts = $FullName -split " "
    if ($parts.Count -lt 2 -or [string]::IsNullOrWhiteSpace($parts[0]) -or [string]::IsNullOrWhiteSpace($parts[1])) {
        Write-Warning "Name incorrect : '$FullName'"
        return $null
    }

    ("{0}{1}" -f $parts[0][0], $parts[1]).ToLower()
}

function splitFullName(){
    param(
    [Parameter(Mandatory=$true)]
    [String]
    $fullname
    )
    $firstName,$lastName = $fullname -Split " "
    return @($firstName,$lastName)
}