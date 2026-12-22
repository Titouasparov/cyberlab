# Deployment

Deploys the multi-group lab on Proxmox or VMware ESXi. Design and addressing rules: [scenarios/common/Terraform/Lab.md](scenarios/common/Terraform/Lab.md).

Run every command from `Deploy/`. The secrets are decrypted to a temporary file for the duration of each command.

A lab is described in `scenarios/<name>/` (see [scenarios/README.md](scenarios/README.md)). Choose the scenario and the hypervisor once per shell:

```bash
export SCENARIO=airocorp LAB_PROVIDER=proxmox TF_WORKSPACE=esxi1
```

`SCENARIO` only drives the Ansible paths: Terraform takes the scenario from the directory its root lives in. `TF_WORKSPACE` names the ESXi to act on: each host is a Terraform workspace, and the credentials of `esxi_hosts` in `secrets.enc.yaml` are read with that key, so the state of one host can never be applied against another. It overrides `terraform workspace select`, and the `cyberlab` commands read it too. `LAB_PROVIDER` (`proxmox` or `esxi`, `esxi` by default) tells the Ansible inventory which Terraform root to read (see [Ansible inventory](#ansible-inventory)).

| Step | Tool | Proxmox | VMware |
|---|---|---|---|
| 1 - Network | Terraform | `terraform/providers/proxmox/01-network` | `terraform/providers/esxi`, with step 3 |
| 2 - Templates | Packer, then Terraform on ESXi | built directly on the host | OVA, imported by `common/Terraform/providers/esxi/templates` |
| 3 - VMs | Terraform | `terraform/providers/proxmox/02-vms` | `terraform/providers/esxi`, with step 1 |
| 4 - Populate VMs | Ansible | same | same |

## Prerequisite

Common:

- The border WAN depends on the hypervisor, not on the scenario: set `border_wan` (`address` in CIDR and `gateway`) in the tfvars of the lab root. Without it the border takes its WAN from DHCP, see [Border WAN on DHCP](#border-wan-on-dhcp)
- `scenarios/$SCENARIO/lab.json`: `admin_user`, `admin_password` and `ssh_public_keys`. A machine can set its own `admin_password`, in every group. A subnet can have a `dhcp` range, and each interface of a machine is static (`host`), on DHCP with a reservation (`host` + `dhcp`) or on a pure DHCP lease (`dhcp`). A machine with a `count` is deployed several times per group: see [scenarios/common/Terraform/Lab.md](scenarios/common/Terraform/Lab.md)
- The WAN MAC of the border is derived from `sha256("<workspace>/<border VM name>/0")` (`<scenario>-border` on ESXi, `border` on Proxmox): fixed for a scenario on a given workspace, different between two hypervisors so that two borders can share a LAN. To get a stable WAN address on a network you do not control, ask for a DHCP reservation on it. It is known before the VM exists, after `terraform apply -refresh-only` on an empty workspace:

  ```bash
  terraform -chdir=scenarios/$SCENARIO/terraform/providers/<provider> output -json lab | jq -r '.vms.border.nics[0].mac'
  ```
- `scenarios/$SCENARIO/ansible/lab_roles.json`: the Ansible groups of each `role` of `lab.json`
- `scenarios/$SCENARIO/groups.json`: the groups and their number of students (bounded by the VPN address plan: 255 with the default `addressing.vpn_peer_newbits`)
- The private key matching `ssh_public_keys` loaded in your agent (`ssh-add ~/.ssh/vyos`): Ansible connects to VyOS with it
- `wireguard-tools` and `sudo` on the machine running Ansible, for the admin VPN
- Ansible dependencies, from `Deploy/scenarios/common/ansible`: `uv pip install -r requirements.txt` and `ansible-galaxy collection install -r requirements.yml`

Proxmox:

- Add your SSH key to `authorized_keys` on the Proxmox instance
- Set `templates` (VM ids of the templates, `winserver2022-mssql` included) and `border_wan` in `scenarios/$SCENARIO/terraform/providers/proxmox/02-vms/variables.auto.tfvars`. Its address must differ from the ESXi border if both labs share a LAN
- `snippets` enabled on the snippets datastore (`local` by default)

VMware:

- SSH enabled on the ESXi. Terraform tries your key, then `esxi_hosts.<workspace>.password` from `secrets.enc.yaml`
- One workspace per host, in the lab root and in the templates root: `terraform -chdir=<root> workspace new esxi2`. Add the host under `esxi_hosts` in the secrets, and its `border_wan` entry in the lab root for a static WAN (two borders on one LAN need two addresses)
- `ovftool` and an `ssh` client on the machine running Terraform
- Set `datastore` in `scenarios/$SCENARIO/terraform/providers/esxi/variables.auto.tfvars` and in `scenarios/common/Terraform/providers/esxi/templates/variables.auto.tfvars`

## Automated deployment

Once the [templates](#2---templates) exist, `cyberlab deploy` chains the steps below for any scenario:
Terraform (network and VMs), [VPN profiles](#vpn-profiles), [vyos](#vyos), [Admin VPN](#admin-vpn),
[flags answer key](#flags-answer-key), `scenarios/$SCENARIO/ansible/playbooks/site.yaml`, then the
[snapshot](#snapshot) `base` of every VM.

```bash
uv run --project ../cyberlab cyberlab deploy --scenario $SCENARIO --provider esxi --workspace esxi1
```

- `--dry-run` prints the commands without running anything, and never writes the decrypted secrets to disk
- Secrets the provider needs and `secrets.enc.yaml` lacks (`esxi_hosts.<workspace>`, `proxmox`) are asked, passwords hidden, and stored encrypted: the file is created with your age key when it does not exist (`.yaml` or `.json`, after the extension), otherwise only that entry is added (`sops set`). Without any age key, it offers to create `~/.config/sops/age/keys.txt`: back it up, nothing decrypts the secrets without it
- `--from <step>` resumes after a failure, `--only <step>` runs one step (`terraform`, `vpn`, `network`, `admin-vpn`, `flags`, `playbooks`, `snapshot`)
- `-e var=value` is passed to `site.yaml`, e.g. `-e iticket_reset_db=true`
- It asks before `terraform apply` (`-y` to skip) and uses `sudo` for the admin VPN
- The `snapshot` step shuts the running VMs down from their guest, takes `base`, and starts them again. A VM that already holds `base` keeps it: [delete](#snapshot) it first to take it again, after a new `site.yaml` for instance. It does not close the internet: run [Close the internet](#close-the-internet) and then `--only snapshot` when the reset point must have it closed
- A scenario needs nothing in the Python code: `terraform/providers/<provider>/` says where it can be deployed, `ansible/playbooks/site.yaml` configures its machines, and the flags step runs only when `ansible/playbooks/flags.yaml` exists

## 1 - Network

Creates the networks of each group: one for transit to the border, plus one per subnet of `lab.json`. VLAN = `group id * 100 + subnet id`.

### Proxmox

Creates its own zone (`cyblab`) and bridge (`vmbrcyb`).

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/01-network apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

### VMware

Creates `vSwitchLab`, which has no uplink, and its port groups. Only the border connects it to the outside.

On ESXi the networks and the VMs share one root, and a plain `apply` here would also clone the VMs
from templates that step 2 has not imported yet. Either go straight to step 2 and let step 3 create
both at once, or create the networks alone:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -target=module.lab.module.network -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

The templates root only needs `VM Network`, so importing them before the lab networks exist is fine.

## 2 - Templates

Only needed once, or after changing a template. Run `packer init` once per folder:

```bash
packer init packer/Env_Linux/
```

```bash
packer init packer/Env_Windows/
```

Each family of templates — `ubuntu`, `vyos`, `winserver2022`, `winenterprise` — is built from one
Packer build, specialised by the var files it is given. They stack in three layers, the same on both
providers: the OS, the build machine, then the template itself. The `vars/README.md` of each
environment says what belongs to each layer, and adding a template is one file in its `templates/`.

`tpl-ubuntu-web` and `tpl-ubuntu-docker` are that base with the runtimes of a family baked
in: Apache, PHP and its extensions, MariaDB, Composer and Node for the first, the Docker engine, its
pre-pulled images and Python for the second, from the scripts of `packer/Env_Linux/scripts/ubuntu`.

Why bake them: installing them at deployment time wants the internet open on every machine of every
group, takes minutes each, and follows moving versions — a lab deployed twice a year apart would not
be the same lab. Nothing *depends* on them, though: the Ansible roles check each runtime and install
what is missing, so a machine on the plain `ubuntu` template still works, only slower.

What never goes in a template: the applications, their databases, the flags and any password. Those
belong to the scenario, change often, and would leak in an image shared between labs. A machine
picks its template with `template:` in `lab.json`.

### Proxmox

Packer creates the templates directly on the Proxmox host.

Packer for vyos:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="vyos.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/vyos/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/templates/router.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for ubuntu (see [Ubuntu VM on DHCP after a replace](#ubuntu-vm-on-dhcp-after-a-replace)):

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="ubuntu.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/server.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for ubuntu-web:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="ubuntu.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/web.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for ubuntu-docker:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="ubuntu.proxmox-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/docker.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Linux; rm -f /tmp/vars.json
```

Packer for windows server:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="windows.proxmox-iso.base-windows" -var-file="packer/Env_Windows/vars/winserver2022/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/templates/server.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Windows; rm -f /tmp/vars.json
```

Packer for the MSSQL server (same base + SQL Server 2022 ISO downloaded in `C:\Install`, installed later by Ansible):

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="windows.proxmox-iso.base-windows" -var-file="packer/Env_Windows/vars/winserver2022/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/templates/mssql.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Windows; rm -f /tmp/vars.json
```

Packer for workstation:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -only="windows.proxmox-iso.base-windows" -var-file="packer/Env_Windows/vars/winenterprise/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winenterprise/proxmox/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winenterprise/templates/workstation.pkrvars.hcl" -var-file=/tmp/vars.json packer/Env_Windows; rm -f /tmp/vars.json
```

### VMware

Packer builds the OVA locally, then Terraform imports them on the ESXi.

Packer for vyos:

```bash
packer build -only="vyos.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/vyos/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/vmware/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/vyos/templates/router.pkrvars.hcl" packer/Env_Linux
```

Packer for ubuntu:

```bash
packer build -only="ubuntu.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/vmware/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/server.pkrvars.hcl" packer/Env_Linux
```

Packer for ubuntu-web:

```bash
packer build -only="ubuntu.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/vmware/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/web.pkrvars.hcl" packer/Env_Linux
```

Packer for ubuntu-docker:

```bash
packer build -only="ubuntu.vmware-iso.base-linux" -var-file="packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/vmware/common.pkrvars.hcl" -var-file="packer/Env_Linux/vars/ubuntu/templates/docker.pkrvars.hcl" packer/Env_Linux
```

Packer for windows server:

```bash
packer build -only="windows.vmware-iso.base-windows" -var-file="packer/Env_Windows/vars/winserver2022/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/vmware/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/templates/server.pkrvars.hcl" packer/Env_Windows
```

Packer for the MSSQL server (same base + SQL Server 2022 ISO downloaded in `C:\Install`, installed later by Ansible):

```bash
packer build -only="windows.vmware-iso.base-windows" -var-file="packer/Env_Windows/vars/winserver2022/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/vmware/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winserver2022/templates/mssql.pkrvars.hcl" packer/Env_Windows
```

Packer for workstation:

```bash
packer build -only="windows.vmware-iso.base-windows" -var-file="packer/Env_Windows/vars/winenterprise/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winenterprise/vmware/common.pkrvars.hcl" -var-file="packer/Env_Windows/vars/winenterprise/templates/workstation.pkrvars.hcl" packer/Env_Windows
```

Import the OVA on the ESXi:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/common/Terraform/providers/esxi/templates apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 3 - VMs

Clones the border, one router per group and the machines of `lab.json` for each group. At this stage, VyOS only has what Ansible needs to connect.

Changing the CPU, memory, a network card or the `cloud-init` config **recreates** the VM.

### Proxmox

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms apply -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

### VMware

The disks are copied on the ESXi itself with `vmkfstools`. `-parallelism` limits the simultaneous copies.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -parallelism=4 -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 4 - Populate VMs

Same steps on both hypervisors.

### Ansible inventory

Nothing to generate: the `lab` inventory plugin (`scenarios/common/ansible/inventory_plugins/lab.py`, enabled by `scenarios/$SCENARIO/ansible/inventory/tf_inventory.yaml`) runs `terraform output -json` in `scenarios/$SCENARIO/terraform/providers/<provider>` each time Ansible starts (in its `*-vms` root when the provider has several, as on Proxmox). A new `apply` is seen by the next playbook.

The provider comes from `LAB_PROVIDER`, or from `provider:` in `tf_inventory.yaml`, which wins over the variable. With the wrong provider, Ansible targets the machines of the other hypervisor: each root has its own `border_wan`, so the border is not at the same address.

To check what Ansible sees:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-inventory -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory --graph
```

| Built from | Content |
|---|---|
| the Terraform output | hosts and `ansible_host` (first NIC), `group_<group>`, `<os>_hosts`, `vyos` / `lab_border` / `lab_routers`, network and firewall variables of each VyOS, user and password of each machine |
| `scenarios/$SCENARIO/ansible/lab_roles.json` | the Ansible groups of each machine, from its `role` |
| `scenarios/$SCENARIO/ansible/inventory/groups.yaml` | the parent groups (domains…), written by hand |

How Ansible reaches each host:

| Hosts | Path | Why |
|---|---|---|
| Border | SSH to its WAN address | |
| Routers | SSH jump through the border | they are configured before the VPN exists |
| Linux and Windows machines | admin VPN | started after the `vyos` step |

A machine whose first NIC is on a pure DHCP lease has no `ansible_host`: its address is only known at boot.

#### Border WAN on DHCP

Without a `border_wan` entry for the workspace (ESXi) or with `border_wan = null` (Proxmox), the border takes its WAN address and default route from the DHCP server of the host network. Terraform does not know that address, so give it to Ansible once the border is up (`show interfaces` on its console, or the IP shown by the ESXi):

```yaml
# scenarios/$SCENARIO/ansible/inventory/host_vars/<scenario>-border.yml (ignored by git)
ansible_host: 192.168.1.37
vyos_wan_subnet: 192.168.1.0/24
```

- `ansible_host`: how Ansible reaches the border, and the routers through it
- `vyos_wan_subnet`: the host network. The border firewall uses it to keep the lab off that network; without it, that rule is not written and the lab machines can reach the host network
- These values win over the ones the inventory plugin builds from Terraform. With a static WAN, the file is not needed
- The VPN profiles need the same address: pass `--endpoint 192.168.1.37` to `cyberlab lab-vpn`. If the lease changes, the profiles already handed out stop working: ask for a reservation on the border WAN MAC when you can

The variables written by hand are in YAML: `scenarios/common/ansible/inventory/group_vars` for what all scenarios share, `scenarios/$SCENARIO/ansible/inventory/group_vars` for the scenario.

### VPN profiles

One profile per student, in `../Wireguard/$SCENARIO/<instance>/peers/<group>/`, and one per administrator in `../Wireguard/$SCENARIO/<instance>/peers/admin/`. The instance is named by the facts, not by the command line, so two hypervisors never overwrite each other's server keys and profiles; the `vyos` step reads the matching `server/vars.json` by itself, from the same state the inventory was built from. Set the number of administrators with `border.vpn.admin_count` in `lab.json`, then run this command and the `vyos` step. Each person keeps their own profile: WireGuard only attaches a key to one machine at a time. Running it again keeps the existing keys, adds new students and revokes those removed from `groups.json`. The endpoint written in the profiles is the WAN address of the border, read from the Terraform output; with a [border WAN on DHCP](#border-wan-on-dhcp), pass it with `--endpoint`.

Proxmox:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms output -json lab | uv run --project ../cyberlab cyberlab lab-vpn --output-dir ../Wireguard/$SCENARIO
```

VMware:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab lab-vpn --output-dir ../Wireguard/$SCENARIO
```

### vyos

Configures the border (one VIF per group on the trunk, routes, NAT, WireGuard), then the routers (interfaces, DHCP and its reservations), and the firewalls of both.

Each VyOS first pins `eth<n>` to the MAC of its NIC `n` (`hw-id`, MACs fixed by Terraform), then reboots if a name changed: otherwise the address of a subnet could land on another subnet.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/common/ansible/playbooks/lab_network.yaml
```

| From | To | Result |
|---|---|---|
| Students of a group (VPN) | `dmz` of their lab | allowed (`router.students_can_reach` in `lab.json`) |
| Students of a group (VPN) | `intra` of their lab, other labs, internet, other students | dropped |
| Administrator (VPN) | every subnet of every lab | allowed: `VPN_ADMIN` group on the border and on each router |
| Machines of a lab (every subnet) | students of their group (VPN) | allowed: reverse shells… (`ANY-TO-TRANSIT` rule 10 on the router, `<GROUP>-TO-VPN` on the border) |
| Machines of a lab | students of another group, administrators (VPN) | dropped |
| `intra` | `dmz` | allowed (`router.allowed_flows` in `lab.json`) |
| `dmz` | `intra` | dropped |
| Machine in `LAB_INSTALLERS` | internet | allowed |
| Machine out of `LAB_INSTALLERS` | internet | dropped |
| A lab | another lab, networks of the host | dropped |

### Admin VPN

The next playbooks reach the machines through it. Keep it up while they run. The profile goes to `/etc/wireguard` because AppArmor can prevent `wg-quick` from reading the home folder on Ubuntu:

```bash
sudo install -m 600 ../Wireguard/$SCENARIO/$TF_WORKSPACE/peers/admin/admin01.conf /etc/wireguard/lab-admin.conf
```

```bash
sudo wg-quick up lab-admin
```

To stop it:

```bash
sudo wg-quick down lab-admin
```

### Flags answer key

Two flags per machine, different in every group: one on the public desktop (Windows) or in the home
of the admin user (Linux), readable by any user of the machine, and one on the desktop of the
Administrator or in `/root`, which takes administrator or root rights. The value is
`md5(<seed>:<group>:<host>:<level>)`, so a flag says which machine was compromised and at which
privilege level. The seed is the timestamp of the first run, kept in the file: running the command
again keeps the flags already handed out, gives its own to a machine added since, and drops the ones
of the machines that are gone. `--rotate` regenerates everything, for the next session of the TP.

`flags_<instance>.json` is both what the `flags` playbook reads and the answer key of the teacher:
it is written with mode 600 and must never be committed (see the pattern in `.gitignore`).

One file per lab instance: two hypervisors hold two distinct labs whose hostnames come from the
same scenario, so a single file would write the flags of one onto the other without failing. A file
that does not exist yet gets a seed of its own, so generating each one separately is what keeps
their flags apart: never copy one to the other.

The instance is the Terraform workspace of the state the facts come from, `default` on Proxmox.
Neither command names it: `cyberlab flags` takes `--output-dir` and builds the file name from the
facts, and the `flags` playbook reads `lab_instance`, set by the inventory plugin from that same
state. So nothing has to repeat it, and no run can write to the answer key of the other lab.

### A lab without a VPN

`border.vpn.enabled = false` deploys a lab with no WireGuard at all. The border then has no way in
of its own, so `border.wan_allowed_sources` becomes mandatory — Terraform refuses the lab without
it — and must list who reaches the machines: your own address rather than its whole `/24`, since
that opening applies to every group alike and bypasses the per-group split of the VPN.

Two steps change: [VPN profiles](#vpn-profiles) is skipped, and `cyberlab lab-vpn` refuses to run
on such a lab; the [vyos](#vyos) step configures no WireGuard and opens the `WAN-TO-LAB` chain on
each group instead. Everything else is identical.

Generate the key, Proxmox:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms output -json lab | uv run --project ../cyberlab cyberlab flags --output-dir scenarios/$SCENARIO/ansible
```

VMware:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab flags --output-dir scenarios/$SCENARIO/ansible
```

### Everything at once

`site.yaml` runs the steps below in order, from `vyos` to `flags`. The [answer key](#flags-answer-key) above must already exist: the last playbook reads it.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/site.yaml
```

Resit session (airocorp): add `-e @scenarios/airocorp/ansible/sessions/resit.yml` to the command, on fresh VMs. See `scenarios/airocorp/ansible/sessions/README.md`.

### dc

Creates the forest of each domain on its DC. The settings of a domain (`domain_name`, `domain_password`, gMSAs…) are in `inventory/group_vars/<domain>_domain.yaml`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/domain_controllers.yaml
```

### ad objects

Populates each domain with `ADCode` and `ad.json` (OUs, users, groups; one key per domain name), then creates the gMSAs and the computer accounts of the servers that use them. Can be run again. Before the join: the servers join already in the groups of their gMSA.

It also imports and links the GPOs of `scenarios/$SCENARIO/ansible/gpos` (`gpos` in `group_vars/<domain>_domain.yaml`; made in GPMC, saved with `Backup-GPO`, one `manifest.xml` for all), and creates the groups they add to local groups of the machines, in `OU=Permissions,OU=Groups`:

| Group | Members | GPO | Local group |
|---|---|---|---|
| `LA_<COMPUTER>` | `local_admin_accounts` of the host, for the hosts of `local_admin_hosts_groups` | `GRP_WKS_LocalAdmins` (Workstations OU) | Administrators |
| `RM_<COMPUTER>` | users of the `winrm_sessions` that target the host | `GRP_SRV_RemoteManagement` (Servers OU) | Remote Management Users |

The groups exist before the join, so the GPO finds them at the first boot. On a machine already joined, a membership change of the GPO itself applies at the next `gpupdate` or reboot.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/ad_objects.yaml
```

### join domain

Joins each Windows host of `domain_members` to its domain (`inventory/groups.yaml`).

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/domain_join.yaml
```

### workstation

Allows Remote Desktop for the domain users, and does the first logon of the accounts in `workstation_users` (`group_vars/workstations.yaml`) with a one-time autologon, so their first RDP session skips "Setting everything up for you". The workstation reboots once per account; a marker in `C:\ProgramData\Lab` keeps it from happening again. Also turns off sleep, hibernation and display timeout (policy keys): in a VM, sleep cuts the network for RDP and Ansible. The workstation must have joined the domain.

Then, for each entry of `winrm_sessions` (`target`, `user`, `password` in `group_vars/workstations.yaml`): allows the CredSSP delegation to the target, and creates a scheduled task `winrmConnection_<target>` (SYSTEM, at boot, started at once) that keeps a CredSSP session open to it as the user (role `winrm_connection`). The password of the user then sits in the LSASS of the target, and in clear text in `C:\ProgramData\Lab\winrmConnection_<target>.ps1` on the workstation. The target needs CredSSP on its WinRM service (`mssql` step) and the user in `RM_<TARGET>` (`ad objects` step); until then the task retries every 30 seconds.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/workstations.yaml
```

### management station (optional)

Installs the AD administration tools (RSAT: AD users and computers, AD PowerShell module, GPMC, DNS) on the hosts of the `management` role. They come from Windows Update: run it before closing the internet. The station must have joined the domain.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/management_stations.yaml
```

### mssql

Installs SQL Server 2022 (skipped if the service exists), then, from `group_vars/mssql_servers.yaml`:

- the impersonation chain, when `mssql_impersonate_login` is defined: this SQL login can impersonate the gMSA running the service, which can impersonate `sa`
- the databases of `mssql_databases` and the roles of their members. For the web application: `db_name`, with `db_user` in `db_datareader`, `db_datawriter` and `db_ddladmin`

Also disables Defender and enables CredSSP on the WinRM service, for the sessions of the workstations (see `workstation`).

Details: `scenarios/common/ansible/ansible_collections/cyberlab/windows/roles/mssql/README.md`. Run it before `dbeaver` and `webapp`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/mssql.yaml
```

### mssql backup

Creates a dummy service `AirocorpSqlBackup` on the SQL Servers (role `windows_service`: it starts and does nothing), and lets the gMSA `sql_svc$` control it (ACE added to the service SDDL). Needs the `ad objects` and `mssql` steps.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/mssql_backup.yaml
```

### dbeaver

Installs DBeaver on the workstations with a saved connection to the SQL Server of their lab, as the SQL login `mssql_impersonate_login` created by the `mssql` step (`group_vars/mssql_servers.yaml`, SQL authentication). The connection is written in the profile of `dbeaver_profile_user` (`group_vars/workstations.yaml`), created by the `workstation` step. Run it before closing the internet.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/dbeaver.yaml
```

### webapp

Deploys the Airocorp Laravel application behind Apache, in HTTPS. `db_engine` in the inventory chooses the database:

- `mariadb`: local MariaDB, created by this step
- `mssql`: the SQL Server of the lab, created by the `mssql` step, which must run first. This step installs the ODBC driver 18 and builds the `sqlsrv` / `pdo_sqlsrv` PHP extensions with PIE: it needs the internet

The `.env` is written from the inventory (`db_name`, `db_user`, `db_password`). Details: `scenarios/$SCENARIO/ansible/playbooks/roles/web_airocorp/README.md`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/webapp.yaml
```

### Flags

Writes on each machine the flags of [the answer key](#flags-answer-key), which must exist before this
playbook runs. It reaches the machines through the admin VPN, so it comes after the [vyos](#vyos) and
[Admin VPN](#admin-vpn) steps:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/flags.yaml
```

### Close the internet

Once everything is deployed, take the machines out of `LAB_INSTALLERS`:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/common/ansible/playbooks/lab_network.yaml -e vyos_firewall_internet=false
```

Running `lab_network.yaml` without this option puts them back.

### Snapshot

Once the lab is deployed **and** configured, take a reset point. Reverting to it brings the lab back
in the time of a boot, instead of replaying Terraform and Ansible. This is the last step of a
deployment, after `site.yaml` and after closing the internet: a snapshot taken earlier would send you
back to machines that still have to be configured.

Power the lab off first, from the hypervisor UI, or with `vim-cmd vmsvc/power.shutdown <vmid>` on
the ESXi and `qm shutdown <vmid>` on the Proxmox: a snapshot of a running VM taken without its RAM is
only crash consistent, and SQL Server and the DC then recover at the next boot. The command refuses
to do it unless you pass `--shutdown`, which shuts the running VMs down from their guest (VMware
Tools on the ESXi, ACPI or the guest agent on Proxmox), takes the snapshot and starts them again,
`--memory`, which keeps the RAM of every VM on the datastore, or `--allow-running`. A VM that already
holds the snapshot is left alone: `create` never replaces one.

On the ESXi:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab snapshots create --name base --secrets /tmp/vars.json; rm -f /tmp/vars.json
```

Reset the whole lab, or one group, or the machine of one student:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab snapshots revert --name base --secrets /tmp/vars.json; rm -f /tmp/vars.json
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab snapshots revert --name base --group beta --only wks01 --secrets /tmp/vars.json; rm -f /tmp/vars.json
```

`list` shows what each VM holds, `delete` removes the snapshot.

On Proxmox, two things change: the facts come from the `proxmox/02-vms` root, and `--provider
proxmox` is needed because the provider defaults to `esxi`. The VM ids are taken from the names of
the lab, on the node of `proxmox.node_name`, through the API at `proxmox.api_url` (which must include
`/api2/json`; when it is not set, `proxmox.url` that Terraform uses followed by `/api2/json`) with the
token of `proxmox.token_id` / `proxmox.token`. That token needs `VM.Audit`, `VM.Snapshot` and
`VM.Snapshot.Rollback` on `/vms` if it was created with privilege separation, and `VM.PowerMgmt` for
`--shutdown`. `TF_WORKSPACE` plays no part here: it only names the ESXi.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms output -json lab | uv run --project ../cyberlab cyberlab snapshots create --provider proxmox --name base --secrets /tmp/vars.json; rm -f /tmp/vars.json
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms output -json lab | uv run --project ../cyberlab cyberlab snapshots revert --provider proxmox --name base --secrets /tmp/vars.json; rm -f /tmp/vars.json
```

`--group`, `--only` and `--include-border` behave the same on both hypervisors.

A revert leaves out the **border**, because it would lose the WireGuard peers added since the
snapshot. Pass `--include-border` to revert it too, and then run [VPN profiles](#vpn-profiles) and
[vyos](#vyos) again, which takes minutes rather than hours.

Two things to watch. The delta of a snapshot grows while the lab runs, so the free space on the
datastore goes down until the next revert, which discards it. And a VM recreated by Terraform loses
its snapshots: take them again after a `-replace`.


## Helpful commands

Recreate specific VMs. The address takes the key `<group>/<machine>` on the module, not on the resource. Check that the plan says `must be replaced`: an address that matches nothing replaces nothing.

On ESXi:

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -var-file=/tmp/vars.json -replace='module.vm["a380/sql01"].terraform_data.vm' -replace='module.vm["a380/wks01"].terraform_data.vm'; rm -f /tmp/vars.json
```

On Proxmox (`module.linux` or `module.windows`):

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms apply -var-file=/tmp/vars.json -replace='module.linux["a380/dmz01"].proxmox_virtual_environment_vm.linux_vm' -replace='module.windows["a380/sql01"].proxmox_virtual_environment_vm.windows_vm'; rm -f /tmp/vars.json
```

List the addresses:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms state list
```

Redeploy the lab of one group. `-replace` takes no wildcard, so the list is built from the state:

```bash
mapfile -t replace < <(terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi state list | grep '\["beta/' | sed 's/^/-replace=/')
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -parallelism=4 -var-file=/tmp/vars.json "${replace[@]}"; rm -f /tmp/vars.json
```

Then Ansible, limited to that group. Every machine of a group is in `group_<group>`, its router
included, and the border is added so that the `vyos` step keeps its VIF and its DHCP; the
configuration of the border is additive, so it does not disturb the other groups:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/site.yaml --limit 'group_beta:lab_border'
```

Adding a group needs no `-replace`: a plain `apply` creates its VMs, and the border is left alone
(see [scenarios/common/Terraform/Lab.md](scenarios/common/Terraform/Lab.md)).

The MAC of each NIC, to request a DHCP reservation or to find a VM on the host. Both stacks pin
every NIC to the MAC computed by the topology module, so these are the ones the VMs really use, and
they are known before the VMs exist:

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | jq -r '.vms[] | "\(.name)\t\(.nics[0].mac)"'
```

The WireGuard profiles of a group, to hand out again after a redeploy:

```bash
ls ../Wireguard/$SCENARIO/$TF_WORKSPACE/peers/beta/
```

## Troubleshooting

### VyOS: `Access denied for 'publickey'`

- Ansible targets the wrong border: check `LAB_PROVIDER` (see [Ansible inventory](#ansible-inventory)).
- The key of `ssh_public_keys` is not in your agent: `ssh-add ~/.ssh/vyos`. Ansible does not read `~/.ssh/config` for the lab addresses.

### CredSSP: `the computer is not trusted`

`Invoke-Command -Authentication Credssp` to a server fails with "A computer policy does not allow the delegation of the user credentials to the target computer because the computer is not trusted", while the policy of the client lists `wsman/<server>`: the client checks the server with Kerberos on `WSMAN/<server>`, and this SPN is missing. Seen on `sql01`, whose computer account is created before the join by `ad_gmsa`: WinRM did not register it.

- Check on the DC: `setspn -L <server>` must list `WSMAN/<server>` and `WSMAN/<server FQDN>`
- Fix: restart WinRM on the server (`Restart-Service WinRM`: it registers them), or `setspn -S WSMAN/<server> <server>` and the same for the FQDN
- The client keeps the failure in cache (`klist get WSMAN/<server>` fails with `0xc000018b`, "no computer account for this workstation trust relationship", which means SPN not found): reboot it, or wait about 15 minutes

### Ubuntu VM on DHCP after a replace

On Ubuntu 26.04, the initramfs (dracut) brings every NIC up on DHCP before cloud-init. At the first boot, cloud-init then cannot rename them to `eth0` / `eth1` (`busy` in `/var/log/cloud-init.log`), its static configuration matches no NIC, and the VM keeps the DHCP leases of the router (`.101`…, two default routes, no internet). It only happens when the router already serves DHCP at that first boot, so after a `-replace` and not on a first `apply`.

Workaround: reboot the VM once. The static configuration then applies.

Fix, not applied yet: remove the network from the initramfs of the Ubuntu template, in the cleaning provisioner of `packer/Env_Linux/base-ubuntu.pkr.hcl`, then rebuild the template:

```
echo 'omit_dracutmodules+=" systemd-networkd network network-legacy network-manager "' > /etc/dracut.conf.d/90-no-network.conf
dracut -f --regenerate-all
```