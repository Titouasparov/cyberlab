# Manual deployment on ESXi (no SSH, no vCenter)

For an ESXi where Terraform cannot run: no SSH (the `esxi/vm` module clones over SSH). Terraform still computes everything (addresses, MACs, cloud-init): it only writes files instead of applying them.

What can write to the ESXi then depends on its license, which `govc license.ls` shows (a read, allowed with any license):

| License | API | Templates | VMs |
|---|---|---|---|
| `eval` (60 days after install) or paid | read-write | `import_templates.sh` (ovftool) | `clone_vms.sh` (govc): linked clones, scripted |
| free (vSphere Hypervisor) | read-only: govc and PowerCLI fail | `import_templates.sh` (ovftool, HTTPS like the UI) | by hand in the host client |

| Step | Where | Tool |
|---|---|---|
| 1. Generate the vmx of every VM | your machine | Terraform + `esxi/gen_vmx.py` |
| 2. Import the templates | ESXi | `esxi/import_templates.sh` or host client |
| 3. Create the vSwitch and port groups | ESXi | host client |
| 4. Create the VMs from their vmx | ESXi | `esxi/clone_vms.sh` (govc) or host client |
| 5. Configure the lab | your machine | Ansible, as usual |

Files:

```
esxi/gen_vmx.py            vmx of every VM, from `terraform output -json vmx`
esxi/templates/*.vmx       vmx of each template, as ESXi 7.0.3 writes it when importing the Packer OVA
esxi/import_templates.sh   imports every Packer OVA as a powered-off template
esxi/clone_vms.sh          creates every VM from its vmx, as a linked clone of its template (govc)
```

## 1. Generate the vmx

From `Deploy/`, for a scenario and a workspace (the groups deployed are the ones whose `workspaces` in `groups.json` names it):

```bash
export SCENARIO=airocorp TF_WORKSPACE=esxi1
ROOT=scenarios/$SCENARIO/terraform/providers/esxi
```

```bash
TF_VAR_esxi_hosts="$(sops -d --extract '["esxi_hosts"]' --output-type json secrets.enc.yaml)" terraform -chdir=$ROOT apply -refresh-only
```

```bash
terraform -chdir=$ROOT output -json vmx > /tmp/vmx.json
```

```bash
python3 scenarios/common/Terraform/scripts/esxi/gen_vmx.py /tmp/vmx.json /tmp/out/
```

`-refresh-only` only writes the outputs to the state: it creates nothing. On a workspace whose state already holds VMs it refreshes them over SSH.

It writes `/tmp/out/<vm>/<vm>.vmx` and prints the template disk of each VM:

```
/tmp/out/alpha-dmz01/alpha-dmz01.vmx  <- copy tpl-ubuntu-web/tpl-ubuntu-web.vmdk
```

Each vmx is the template's vmx (from `esxi/templates/`) minus its own name, UUIDs, NICs and guestinfo, plus the VM's: `displayName`, `numvcpus`, `memSize`, `firmware`, `guestOS`, one `ethernetN` per NIC (port group, `vmxnet3`, static MAC) and the `guestinfo.metadata` / `guestinfo.userdata` read by cloud-init (Linux, VyOS) and Cloudbase-Init (Windows). It is what `modules/esxi/vm/templates/clone.sh.tftpl` writes on the ESXi.

**`vmx.json` and the vmx hold the admin passwords** (base64 in `guestinfo`): keep them out of the repository, and delete them once the lab is deployed.

## 2. Import the templates

Once per ESXi. Each Packer OVA (`Deploy/packer/output/tpl-*/tpl-*.ova`) becomes a powered-off VM of the same name, on `datastore1`:

```bash
ESXI_PASSWORD='...' scenarios/common/Terraform/scripts/esxi/import_templates.sh <esxi_host> [datastore] [ova_dir]
```

By hand: host client → Virtual Machines → Create / Register VM → Deploy a virtual machine from an OVF or OVA file. Name the VM exactly like the OVA (`tpl-ubuntu-web`…), thin disk, network `VM Network`, do not power it on.

The vmx of step 1 point at `tpl-*.vmdk`: the datastore must then hold `tpl-<name>/tpl-<name>.vmdk`, which is what the import writes when the VM is named like the OVA.

## 3. vSwitch and port groups

**Before any VM is powered on**: a VM started while its port group is missing comes up with that NIC disconnected, and stays so across reboots of the guest. On VyOS, `show interfaces` then shows `u/D` on the interface. Power the VM off and on from the ESXi (or untick and tick *Connected*) once the port group exists.

In the host client → Networking:

1. **Virtual switches → Add standard virtual switch**: the lab vSwitch, **with no uplink** (the lab only reaches the outside through the border). Its name is `lab_vswitch` in the scenario root (`vSwitchAirocorp` for airocorp).
2. **Port groups → Add port group**, all on that vSwitch:

| Port group | VLAN ID | Attached to |
|---|---|---|
| `<scenario>-trunk` (`trunk_portgroup` in the root, `airocorp-trunk` for airocorp) | **4095** (all VLANs) | border `eth1`, which carries one VIF per group |
| `<group>-<subnet>`, e.g. `alpha-transit`, `alpha-dmz`, `alpha-intra` | `<group id> × 100 + <subnet id>` | group router and machines |

The border's `eth0` stays on `VM Network` (the WAN), like the templates.

The exact list comes from Terraform, after step 1:

```bash
terraform -chdir=$ROOT output -json lab | jq -r '.networks[] | "\(.portgroup)\t\(.vlan)\t\(.cidr)"' | sort -t$'\t' -k2n
```

```
alpha-transit   100     10.128.16.0/24
alpha-dmz       101     10.128.17.0/24
alpha-intra     102     10.128.18.0/24
...
```

A name has to match the vmx exactly (`ethernetN.networkName`): case and dashes included.

## 4. Create the VMs

### With govc: linked clones (evaluation or paid license)

```bash
GOVC_URL=<esxi_host> GOVC_PASSWORD='...' scenarios/common/Terraform/scripts/esxi/clone_vms.sh /tmp/out [datastore]
```

For each vmx, the script creates the folder `<vm>`, uploads the vmx without its `scsi0:0` disk, registers it, attaches the template's disk **as a linked clone** (`govc vm.disk.attach -link=true`: a delta disk in `<vm>/`, whose parent is `tpl-<name>/tpl-<name>.vmdk`), then powers the VM on. About 15 s per VM, and nothing but the vmx is sent: the templates already on the datastore are used.

A linked clone only takes the space it writes (about 40 MB after the first boot of an Ubuntu). A plain copy of the disk (`govc datastore.cp`) comes out thick, at the full size of the template's disk: 20 GB for Linux and VyOS, 60 GB for Windows, about 220 GB per group.

In return, **the templates must stay as they are while a clone exists**: never power them on, edit or delete them, they are the base disk of every clone. Destroying a clone (`govc vm.destroy <vm>`, or Delete in the host client) only removes its own delta.

### By hand, in the host client (free license)

For each VM, with the line printed by `gen_vmx.py`:

1. Storage → Datastore browser → `datastore1` → **Create directory** `<vm>`.
2. Open `tpl-<name>/`, select `tpl-<name>.vmdk` → **Copy** to `<vm>/`, **under the same name**: the vmx points at `tpl-<name>.vmdk`. The copy is made on the ESXi.
3. In `<vm>/` → **Upload** `<vm>.vmx`.
4. Right click on `<vm>.vmx` → **Register VM**, then power it on.

The host client cannot make linked clones: each copy is a full disk, likely thick like `govc datastore.cp` (20 GB per Linux or VyOS VM, 60 GB per Windows one). Check the free space of the datastore against the number of VMs before starting.

### With ovftool, if neither works

`ovftool` deploys a vmx with a local copy of the template's disk, extracted from its OVA, and keeps the MACs and guestinfo only with `--exportFlags=mac,extraconfig` (`--extraConfig:` refuses the `ethernetN.*` keys):

```bash
tar -xOf tpl-<name>.ova --wildcards '*.vmdk' > tpl-<name>.vmdk   # next to <vm>.vmx
ovftool --noSSLVerify --allowExtraConfig --exportFlags=mac,extraconfig -ds=datastore1 -dm=thin --powerOn <vm>.vmx 'vi://root@<esxi_host>/'
```

The disk is sent again for every VM (about 2 minutes for 4 GB on a LAN), but comes out thin.

## 5. Check and configure

At the first boot, cloud-init / Cloudbase-Init set the hostname, the addresses on each NIC (matched by MAC), the admin account, and remove the `ubuntu` account of the Linux templates. The host client shows the hostname and addresses reported by the VMware Tools within a minute.

On the border, the WAN address is the one of `border_wan_addresses` for the workspace. Then Ansible runs as in [Deployment.md](../../../../Deployment.md), possibly limited to some groups:

```bash
ansible-playbook -i scenarios/$SCENARIO/ansible/inventory/ scenarios/$SCENARIO/ansible/playbooks/site.yaml --limit 'group_alpha,lab_border'
```

## When the templates change

`esxi/templates/*.vmx` only depend on the template's hardware (disk name, controller, hardware version). Fetch them again from the datastore (`tpl-<name>/tpl-<name>.vmx`) if a Packer template's hardware changes. What is installed in a template changes nothing here.
