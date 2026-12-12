# Runs a T-SQL batch on the local instance as sa (the instance is installed in mixed mode), inside
# -Database (master by default).
# The values come from the JSON object in $env:SQL_PARAMS and are passed as SQL parameters
# (@name), never concatenated into the SQL: a quote in a password cannot break the batch.
# Prints "changed" when the batch returns 1 (first column of its first row), "ok" otherwise.
param(
    [Parameter(Mandatory)][string]$File,
    [string]$Server = "localhost",
    [string]$Database = "master"
)
$ErrorActionPreference = "Stop"

$builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$builder["Data Source"] = $Server
$builder["Initial Catalog"] = $Database
$builder["User ID"] = "sa"
$builder["Password"] = $env:SA_PASSWORD

$conn = New-Object System.Data.SqlClient.SqlConnection $builder.ConnectionString
$conn.Open()
try {
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = Get-Content -Raw -Path $File
    $params = $env:SQL_PARAMS | ConvertFrom-Json
    foreach ($param in $params.PSObject.Properties) {
        [void]$cmd.Parameters.AddWithValue("@$($param.Name)", [string]$param.Value)
    }
    if ($cmd.ExecuteScalar() -eq 1) { "changed" } else { "ok" }
}
finally {
    $conn.Close()
}
