# Deployment

Deploys the multi-group lab on Proxmox or VMware ESXi. Design and addressing rules: [Terraform/Lab.md](Terraform/Lab.md).

Run every command from `Deploy/`. The secrets are decrypted to a temporary file for the duration of each command.

| Step | Tool | Proxmox | VMware |
|---|---|---|---|
| 1 - Network | Terraform | `proxmox/01-network` | `esxi/01-network` |
| 2 - Templates | Packer, then Terraform on ESXi | built directly on the host | OVA, imported by `esxi/02-templates` |
| 3 - VMs | Terraform | `proxmox/02-vms` | `esxi/03-vms` |
| 4 - Populate VMs | Ansible | same | same |

## Prerequisite

Common:

- `lab.json`: `border.wan_address`, `wan_gateway`, `admin_password` and `ssh_public_keys`
- `groups.json`: the groups and their number of students (5 at most)
- The private key matching `ssh_public_keys` loaded in your agent (`ssh-add ~/.ssh/vyos`): Ansible connects to VyOS with it
- `wireguard-tools` and `sudo` on the machine running Ansible, for the admin VPN
- Ansible dependencies, from `Deploy/ansible`: `uv pip install -r requirements.txt` and `ansible-galaxy collection install -r requirements.yml`

Proxmox:

- Add your SSH key to `authorized_keys` on the Proxmox instance
- Set `templates` and `border_wan_address` in `Terraform/proxmox/02-vms/variables.auto.tfvars`. This address must differ from the ESXi border if both labs share a LAN
- `snippets` enabled on the snippets datastore (`local` by default)

VMware:

- SSH enabled on the ESXi. Terraform tries your key, then `esxi.password` from `secrets.enc.yaml`
- `ovftool` and an `ssh` client on the machine running Terraform
- Set `datastore` in `Terraform/esxi/*/variables.auto.tfvars`

## 1 - Network

Creates the networks of each group: one for transit to the border, plus one per subnet of `lab.json`. VLAN = `group id * 100 + subnet id`.

### Proxmox

Creates its own zone (`cyblab`) and bridge (`vmbrcyb`).

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/proxmox/01-network apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

### VMware

Creates `vSwitchLab`, which has no uplink, and its port groups. Only the border connects it to the outside.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/01-network apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 2 - Templates

Only needed once, or after changing a template. Run `packer init` once per folder:

```bash
packer init packer/Env_Linux/
```

```bash
packer init packer/Env_Windows/
```

### Proxmox

Packer creates the templates directly on the Proxmox host.

Packer for vyos:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="vyos.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/vyos/proxmox/tpl-vyos-server-proxmox.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/tpl-vyos-server-common.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for ubuntu:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="ubuntu.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/proxmox/tpl-ubuntu-server-proxmox.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/tpl-ubuntu-server-common.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for windows server:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="windows.proxmox-iso.base-windows" -var-file="packer/Env_Windows/vars/winServer2022/Proxmox/tpl-winserver2022-proxmox.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winServer2022/tpl-winserver2022-common.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Windows; rm -f /tmp/vars.json
```

Packer for workstation:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="windows.proxmox-iso.base-windows" -var-file="packer/Env_Windows/vars/winEnterprise/Proxmox/tpl-wk-windows-proxmox.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winEnterprise/tpl-wk-windows-common.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Windows; rm -f /tmp/vars.json
```

### VMware

Packer builds the OVA locally, then Terraform imports them on the ESXi.

Packer for vyos:

```bash
packer build -only="vyos.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/vyos/vmware/tpl-vyos-server-vmware.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/tpl-vyos-server-common.pkrvars.hcl" packer/Env_Linux
```

Packer for ubuntu:

```bash
packer build -only="ubuntu.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/vmware/tpl-ubuntu-server-vmware.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/tpl-ubuntu-server-common.pkrvars.hcl" packer/Env_Linux
```

Packer for windows server:

```bash
packer build -only="windows.vmware-iso.base-windows" -var-file="packer/Env_Windows/vars/winServer2022/Vmware/tpl-winserver2022-vmware.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winServer2022/tpl-winserver2022-common.pkrvars.hcl" packer/Env_Windows
```

Packer for workstation:

```bash
packer build -only="windows.vmware-iso.base-windows" -var-file="packer/Env_Windows/vars/winEnterprise/Vmware/tpl-wk-windows-vmware.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winEnterprise/tpl-wk-windows-common.pkrvars.hcl" packer/Env_Windows
```

Import the OVA on the ESXi:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/02-templates apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 3 - VMs

Clones the border, one router per group and the machines of `lab.json` for each group. At this stage, VyOS only has what Ansible needs to connect.

Changing the CPU, memory, a network card or the `cloud-init` config **recreates** the VM.

### Proxmox

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/proxmox/02-vms apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

### VMware

The disks are copied on the ESXi itself with `vmkfstools`. `-parallelism` limits the simultaneous copies.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/03-vms apply -parallelism=4 -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 4 - Populate VMs

Same steps on both hypervisors, apart from the inventory command.

### Generate the Ansible inventory

To run after each `apply`, and when switching hypervisor: both share `group_vars` and `host_vars`.

Proxmox:

```bash
terraform -chdir=Terraform/proxmox/02-vms output -json lab | uv run --project ../cyberlab cyberlab inventory --roles-file ansible/lab_roles.json --output ansible/inventory/hosts.json
```

VMware:

```bash
terraform -chdir=Terraform/esxi/03-vms output -json lab | uv run --project ../cyberlab cyberlab inventory --roles-file ansible/lab_roles.json --output ansible/inventory/hosts.json
```

| Generated file | Content |
|---|---|
| `inventory/hosts.json` | hosts, `ansible_host` and groups |
| `inventory/host_vars/<vm>.json` | network config of each VyOS |
| `inventory/group_vars/lab_linux.json`, `lab_windows.json` | credentials of the machines |
| `inventory/group_vars/lab_routers.json` | SSH proxy of the routers |

How Ansible reaches each host:

| Hosts | Path | Why |
|---|---|---|
| Border | SSH to its WAN address | |
| Routers | SSH jump through the border | they are configured before the VPN exists |
| Linux and Windows machines | admin VPN | started after the `vyos` step |

Generated files are in JSON and replaced each time. Files written by hand are in YAML and left untouched. A group cannot have both: Ansible only loads one file per name.

### VPN profiles

One profile per student, in `../Wireguard/lab/peers/<group>/`, and one administrator profile in `../Wireguard/lab/peers/admin/`. Running it again keeps the existing keys, adds new students and revokes those removed from `groups.json`.

```bash
uv run --project ../cyberlab cyberlab lab-vpn --groups-file Terraform/lab-config/groups.json --endpoint <BORDER_WAN_IP> --output-dir ../Wireguard/lab
```

### vyos

Configures the border (one VIF per group on the trunk, routes, NAT, WireGuard), then the routers (interfaces, DHCP), and the firewalls of both.

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/lab_network.yaml -e "@../Wireguard/lab/server/vars.json"
```

| From | To | Result |
|---|---|---|
| Students of a group (VPN) | `dmz` of their lab | allowed (`vyos_firewall_student_subnets`) |
| Students of a group (VPN) | `intra` of their lab, other labs, internet, other students | dropped |
| Administrator (VPN) | every subnet of every lab | allowed: `VPN_ADMIN` group on the border and on each router |
| `intra` | `dmz` | allowed |
| `dmz` | `intra` | dropped |
| Machine in `LAB_INSTALLERS` | internet | allowed |
| Machine out of `LAB_INSTALLERS` | internet | dropped |
| A lab | another lab, networks of the host | dropped |

### Admin VPN

The next playbooks reach the machines through it. Keep it up while they run:

```bash
sudo wg-quick up ../Wireguard/lab/peers/admin/admin.conf
```

To stop it:

```bash
sudo wg-quick down ../Wireguard/lab/peers/admin/admin.conf
```

### dc

Creates the domain, the SQL Server service account, then populates the AD with `ADCode`.

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/domain_controller.yml
```

### join domain

Joins each member to the domain of its group.

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/domain_join.yaml
```

### workstation

Allows Remote Desktop for the domain users. The workstation must have joined the domain.

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/workstation.yaml
```

### mssql

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/mssql.yaml
```

### webapp

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/cyberlab.yaml
```

### Close the internet

Once everything is deployed, take the machines out of `LAB_INSTALLERS`:

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.json ansible/playbooks/lab_network.yaml -e "@../Wireguard/lab/server/vars.json" -e vyos_firewall_internet=false
```

Running `lab_network.yaml` without this option puts them back.
