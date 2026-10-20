
# Install Packer

With choco
```Powershell
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
```

```Powershell
choco install packer
```

# Generate unattend.xml


1. Install Microsoft ADK
2. Open System Image Manager
3. Mount the ISO file and extract src/install.win
4. Right click in windows image and import the install.win click yes
5. See https://www.starwindsoftware.com/blog/windows-server-2025-unattend-xml-answer-file-creation/

>[!WARNING] Remove the key tag from the xml and the product key


# Build template

First setup the network with terraform

1. Build router:
```bash
packer build -var-file=".\tpl-vyos-server.pkvars.hcl" -var-file="..\common\common.pkrvars.hcl" .
```

2. Build DC :
3. Build Windows Wk templates
4. Build linux vms