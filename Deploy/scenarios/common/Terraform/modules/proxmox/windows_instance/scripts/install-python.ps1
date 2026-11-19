$pythonPath = "https://www.python.org/ftp/python/3.14.8/python-3.14.8-amd64.exe"
$installerPath = "C:\Windows\Temp\python.exe"

Invoke-WebRequest -Uri $pythonPath -OutFile $installerPath

Start-Process -FilePath $installerPath -ArgumentList "/quiet InstallAllUsers=1 PrependPath=1" -Wait -NoNewWindow
Wait-Process -Name "python*" -ErrorAction SilentlyContinue

$oldPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
$newPath = "$oldPath;C:\Program Files\Python314\;C:\Program Files\Python314\Scripts\"
[Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")

Remove-Item -Path $installerPath -Force