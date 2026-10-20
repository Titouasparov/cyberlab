# Unattend files

File used for automating windows install.
Specifies:
- Disk partitioning
- Accept EULA
- Admin account
- Version of windows
- Firewall rules
- Startup scripts
- ...
We mainly use it for partioning the disks, create the local admin account, specify a startup script and install the virtio drivers so the disks and network work.
# Packer

Create the templates

`sources.pkr.hcl` defines the core structure of the template.
=> Defines a proxmox iso source which states:
- Proxmox connexion
- Templates specifications
- Qemu_agnet for communication between the VM and proxmox
- efi config
- Network adapter
- scsi controller
- boot keys
- Winrm credentials (from the unattend file)
- Mounted ISO
	- boot
	- virtio drivers (networking and disks)

This file is generic and can be ran by specifying a variable file allowing for choosing the iso, core number, disk size...

###  WINDOWS:
2 variable files are available:
- `tpl-dc-server.pkvars.hcl`
- `tpl-wk-windows.pkvars.hcl`

Those files also specify the unattend files to use:
- one for the first boot
- one for the second boot (post sysprep)
and some provisionning scripts:
- install some drivers
- updates
- install cloudbase init

**Unattend Files & Provisioning**

- **First Boot (`autounattend.xml`):** Automates the Windows setup (OOBE=out of box experience, partitioning, local Admin setup) and runs `FirstLogonCommands` to enable WinRM and install the VirtIO tools / QEMU agent.
    
- **Provisioning Scripts:** Once connected via WinRM, Packer runs scripts to install updates, drivers, and **Cloudbase-Init** (the Windows equivalent of Cloud-Init) to prepare the machine for Terraform. The cloudbase init conf is uploaded from our local machine to the host.
    
-  **Second Boot (Sysprep):** A `sysprep-unattend.xml` file is copied over to generalize the OS (stripping SIDs) before Proxmox converts the VM into a template.

![[Pasted image 20261007005342.png]]
# Terraform

Terraform takes over to instantiate the lab from the Packer templates.

- **Template Cloning:** Terraform uses the Proxmox API to clone the Packer templates (DC, Workstations, Linux) into live VMs.
    
- **Cloud-Init / Cloudbase-Init Injection:** Terraform passes environment-specific variables directly into the VMs on boot via an iso file (with a powershell script in a very specific directory):
    
    - Hostnames (e.g., `dc01`).
        
    - Network settings (Static IPs or DHCP).
        
    - Default credentials and SSH keys.
        
- **Resource Management:** Handles the overarching lab state, defining the network layout, VM sizing, and boot order.

Module code structure
- Windows Instance Module (with variables)
	- VM name 
	- target node
	- scripts to run
	- network name
	- cores
	- change Admin password (created by cloud init)
	- IP Address
	- ...
- Linux Instance Module

The `variables.tfvars` contains a map of all the lab machine specifications:
![[Pasted image 20261007005312.png]]
# Ansible

Ansible handles the internal OS configuration and service deployment (using WinRM for Windows).

- **Domain Controller Setup:** Runs the `domain_controller.yml` playbook on the  server to promote it as the root DC of the new forest (e.g., `cyberlab.local`).
    
- **AD Populating:** Pushes custom PowerShell modules (like `randomAD.psm1`) to the DC and executes them to automatically generate a realistic Active Directory structure (OUs, groups, and random users based on JSON input).
    
- **Workstation Enrollment:** Joins the newly deployed Windows and Linux endpoints to the domain and applies specific lab configurations or security baselines.
