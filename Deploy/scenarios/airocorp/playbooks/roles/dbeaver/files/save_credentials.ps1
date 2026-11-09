# Writes the credentials of a DBeaver connection to credentials-config.json.
# DBeaver encrypts this file with AES-128-CBC and a key built into the program;
# the file starts with the IV.
param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][string]$Connection,
    [Parameter(Mandatory)][string]$User,
    [Parameter(Mandatory)][string]$Password
)
$ErrorActionPreference = "Stop"

$json = @{ $Connection = @{ "#connection" = @{ user = $User; password = $Password } } } | ConvertTo-Json -Compress -Depth 3

$aes = [Security.Cryptography.Aes]::Create()
$aes.Key = [byte[]](0xba, 0xbb, 0x4a, 0x9f, 0x77, 0x4a, 0xb8, 0x53, 0xc9, 0x6c, 0x2d, 0x65, 0x3d, 0xfe, 0x54, 0x4a)
$bytes = [Text.Encoding]::UTF8.GetBytes($json)
$encrypted = $aes.CreateEncryptor().TransformFinalBlock($bytes, 0, $bytes.Length)
[IO.File]::WriteAllBytes($Path, $aes.IV + $encrypted)
