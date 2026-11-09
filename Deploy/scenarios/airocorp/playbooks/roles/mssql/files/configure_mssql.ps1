# Creates a SQL Server login (SQL authentication, not a domain account) allowed to
# impersonate the service account, which can itself impersonate sa.
# Connects with sa: the instance is installed in mixed mode.
param(
    [string]$Server = "localhost",
    [Parameter(Mandatory)][string]$SaPassword,
    [Parameter(Mandatory)][string]$Login,          # SQL login
    [Parameter(Mandatory)][string]$LoginPassword,
    [Parameter(Mandatory)][string]$ServiceLogin    # DOMAIN\svc_sql$
)
$ErrorActionPreference = "Stop"

$password = $LoginPassword.Replace("'", "''")
$query = @"
IF SUSER_ID('$Login') IS NULL
    CREATE LOGIN [$Login] WITH PASSWORD = N'$password', CHECK_POLICY = OFF, DEFAULT_DATABASE = [master];
ELSE
    ALTER LOGIN [$Login] WITH PASSWORD = N'$password';
IF SUSER_ID('$ServiceLogin') IS NULL CREATE LOGIN [$ServiceLogin] FROM WINDOWS;
GRANT IMPERSONATE ON LOGIN::[$ServiceLogin] TO [$Login];
GRANT IMPERSONATE ON LOGIN::[sa] TO [$ServiceLogin]
"@

$conn = New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=master;User ID=sa;Password=$SaPassword"
$conn.Open()
try {
    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $query
    $cmd.ExecuteNonQuery() | Out-Null
} finally {
    $conn.Close()
}
