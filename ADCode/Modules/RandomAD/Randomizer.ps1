$fetchURL = "https://1000randomnames.com/"

function fetchRandomNames {
    param(
        [Parameter(Mandatory = $True)][int]$userNumber
    )

    $content = Invoke-WebRequest $fetchURL -UseBasicParsing | Select-Object -ExpandProperty Content

    $content -match '(?s)lastNames = \[(.*?),\s*\]' | Out-Null
    $lastNames = ($Matches[1] -split ",").Trim("`r", "`n", " ", '"')

    $content -match '(?s)maleFirstNames = \[(.*?),\s*\]' | Out-Null
    $maleFirstNames = ($Matches[1] -split ",").Trim("`r", "`n", " ", '"')

    $content -match '(?s)femaleFirstNames = \[(.*?),\s*\]' | Out-Null
    $femaleFirstNames = ($Matches[1] -split ",").Trim("`r", "`n", " ", '"')

    $halfCount   = [int][Math]::Truncate($userNumber / 2)
    $maleCount   = $halfCount
    $femaleCount = $halfCount

    if ($userNumber % 2 -ne 0) {
        if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) {
            $maleCount++
        } else {
            $femaleCount++
        }
    }

    $selectedMales   = $maleFirstNames   | Get-Random -Count $maleCount
    $selectedFemales = $femaleFirstNames | Get-Random -Count $femaleCount

    $firstNames = @($selectedMales) + @($selectedFemales)

    $selectedLastNames = $lastNames | Get-Random -Count $userNumber

    $fullNames = for ($i = 0; $i -lt $userNumber; $i++) {
        "$($firstNames[$i]) $($selectedLastNames[$i])"
    }

    return $fullNames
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