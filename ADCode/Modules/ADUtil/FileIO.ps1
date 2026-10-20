function getGroupsFromFile([string]$filePath){
    return ((Get-Content $filePath | ConvertFrom-Json).groups.foreach({$_.Name}))
}

function getOUsFromFile([string]$filePath){
    return (Get-Content $filePath | ConvertFrom-Json).OUs
}

function getUsersFromFile([string]$filePath){
    $users = @()
    switch ($filePath) {
        { $_.EndsWith(".json") } {
            $users += (Get-Content $filePath | ConvertFrom-Json).users | ForEach-Object { $_.Name }
        }
        { $_.EndsWith(".txt") } {
            $users += Get-Content $filePath
        }
        default {
            Write-Error "The user file has to be a valid json file or a txt file : $filePath"
        }
    }
    return $users
}