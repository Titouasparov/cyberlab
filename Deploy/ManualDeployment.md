# Manual deployment on ESXi

For an ESXi where Terraform cannot deploy: no SSH, no vCenter. Terraform state can be used as it outputs one `.vmx` per VM instead of creating it (with --refresh-only). The VMs are then created on the ESXi from those files, and Ansible configures them as in [Deployment.md](Deployment.md).

It applies to every scenario on ESXi. All commands run from `Deploy/`.

| Step | Where | Tool |
|---|---|---|
| [1. Generate the vmx](#1-generate-the-vmx) | the deployment machine, before the deployment | Terraform + `gen_vmx.py` |
| [2. Import the templates](#2-import-the-templates) | ESXi | host client, or `import_templates.sh` (ovftool) |
| [3. Create the vSwitch and the port groups](#3-create-the-vswitch-and-the-port-groups) | ESXi | host client |
| [4. Create the VMs](#4-create-the-vms) | ESXi | `clone_vms.sh` (govc, linked clones), ovftool, or host client |
| [5. Configure with Ansible](#5-configure-with-ansible) | the deployment machine | Ansible, VPN profiles |
| [6. Snapshots](#6-snapshots) | ESXi | govc or host client |

What can write to the ESXi depends on its license (host client → **Manage** → **Licensing**, or `govc license.ls`):

| License | API | Step 4 |
|---|---|---|
| `Evaluation Mode` (60 days after install) or paid | read-write | `clone_vms.sh`: linked clones, scripted |
| `VMware vSphere 7 Hypervisor` (free) | read-only: govc fails | host client by hand, or ovftool |

ovftool goes through HTTPS like the host client: it works with any license.

## The scenarios

| | airocorp | iticket |
|---|---|---|
| Groups × students | 6 × 3 (`a220`, `a320`, `a330`, `a340`, `a350`, `a380`) | 1 × 18 (`web`) |
| VMs | 31: border, then per group `router`, `dc01`, `sql01`, `wks01`, `dmz01` | 3: border, `web-web01`, `web-web02` |
| Templates | `tpl-vyos-router`, `tpl-ubuntu-web`, `tpl-win2022-server`, `tpl-win2022-mssql`, `tpl-win2022-enterprise` | `tpl-vyos-router`, `tpl-ubuntu-docker` |
| RAM / vCPU of the VMs | 98 GB / 62 | 14 GB / 6 (6 GB per `web` VM, for its 3 stacks) |
| vSwitch | `vSwitchAirocorp` | `vSwitchITicket` |
| Trunk port group (VLAN 4095) | `airocorp-trunk` | `iticket-trunk` |
| Subnet port groups | 18: `<group>-transit`, `<group>-dmz`, `<group>-intra` | 1: `web-web` |
| Lab range | `10.128.0.0/16` | `10.129.0.0/16` |

For scenarios with no group router (`"subrouter": false` in its `lab.json`): the border routes all the subnets. Each `web` VM runs 3 copies of the iTicket stack in Docker (`webapp_number`), 6 labs in all.

Both scenarios can share one ESXi: their vSwitches, port groups, lab ranges and border names differ.

## 1. Generate the vmx

On the deployment machine, pick the scenario and the workspace:

```bash
export SCENARIO=airocorp TF_WORKSPACE=esxi1 LAB_PROVIDER=esxi
```

```bash
ROOT=scenarios/$SCENARIO/terraform/providers/esxi
```

The workspace does more than name a host:

- the groups deployed are the ones whose `workspaces` in `groups.json` name it (all of them without the attribute). airocorp only lists `esxi1`
- the MACs are derived from it: keep the same workspace for the whole deployment, Ansible included
- the provider connects to `esxi_hosts.<workspace>` of `secrets.enc.yaml` as soon as Terraform runs, even with nothing to create: that entry must point to **an ESXi reachable over SSH**. A mock or unreachable entry (e.g. `127.0.0.1`, `test`/`test`) does **not** work: the provider probes the host with ESXi commands and stops on `Failed to connect to esxi host`. To generate the vmx with **no ESXi at all**, use the offline generator instead (see [Generate the vmx without an ESXi](#generate-the-vmx-without-an-esxi) below).

ex (a real, SSH-reachable ESXi):
```yaml
esxi_hosts:
   esxi1:
      username: root
      password: <password>
      esxi_host: 192.168.1.144
```

Choose the WAN of the border (address used to reach internet + gateway). Without a `border_wan` entry for the workspace in `$ROOT/variables.auto.tfvars`, the border takes its WAN address from DHCP (see [Border WAN on DHCP](Deployment.md#border-wan-on-dhcp)). With one, it is static:

```hcl
border_wan = {
  esxi1 = { address = "192.168.1.50/24", gateway = "192.168.1.254" }
}
```

Then write the outputs to the state (nothing is created) and generate the vmx:

```bash
TF_VAR_esxi_hosts="$(sops -d --extract '["esxi_hosts"]' --output-type json secrets.enc.yaml)" terraform -chdir=$ROOT apply -refresh-only
```

Extract the custom parts of the vmx for each vm from the state
```bash
terraform -chdir=$ROOT output -json vmx > /tmp/vmx.json
```

generate the full .vmx files:
```bash
scenarios/common/Terraform/scripts/esxi/gen_vmx.py /tmp/vmx.json /tmp/out/$SCENARIO/
```

### Generate the vmx without an ESXi

The `esxi` root above always connects (its `network` module creates `esxi_*` resources). To produce the
same vmx on a machine with no ESXi (a dev box, CI), use the provider-less `offline` root: it computes
the identical outputs and never connects. Read them from a plan, never apply:

```bash
OFF=scenarios/$SCENARIO/terraform/providers/offline
terraform -chdir=$OFF init
# -out and the plan file are relative to the -chdir directory, so no $OFF prefix here
terraform -chdir=$OFF plan -out=plan.bin
terraform -chdir=$OFF show -json plan.bin | jq '.output_changes.vmx.after' > /tmp/vmx.json
scenarios/common/Terraform/scripts/esxi/gen_vmx.py /tmp/vmx.json /tmp/out/$SCENARIO/
```

The lab facts for the Ansible inventory come out the same way: `jq '.output_changes.lab.after'`. This
root needs no `secrets.enc.yaml`. The real deployment still runs against `providers/esxi`.

It writes `/tmp/out/<scenario>/<vm>/<vm>.vmx` and prints the template disk of each VM:

```
/tmp/out/iticket/iticket-border/iticket-border.vmx  <- copy tpl-vyos-router/tpl-vyos-router.vmdk
/tmp/out/iticket/web-web01/web-web01.vmx  <- copy tpl-ubuntu-docker/tpl-ubuntu-docker.vmdk
/tmp/out/iticket/web-web02/web-web02.vmx  <- copy tpl-ubuntu-docker/tpl-ubuntu-docker.vmdk
```

And the list of port groups, for step 3:

```bash
terraform -chdir=$ROOT output -json lab | jq -r '.networks[] | "\(.portgroup)\t\(.vlan)\t\(.cidr)"' | sort -t$'\t' -k2n
```

Each vmx is the template's vmx (`scripts/esxi/templates/`) minus its own name, UUIDs, NICs and guestinfo, plus the VM's: `displayName`, `numvcpus`, `memSize`, `firmware`, `guestOS`, one `ethernetN` per NIC (port group, `vmxnet3`, static MAC) and the `guestinfo.metadata` / `guestinfo.userdata` read by cloud-init (Linux, VyOS) and Cloudbase-Init (Windows) at the first boot.


Prerequisites for deployment: `/tmp/out/<scenario>/`, the Packer OVAs of the scenario (`packer/output/tpl-*/tpl-*.ova`), the list of port groups, and this repository with its Terraform state (Ansible reads the facts from it).

## 2. Import the templates

Once per ESXi, only the templates of the scenario. Each Packer OVA becomes a powered-off VM **named exactly like the OVA**: the vmx point at `tpl-<name>/tpl-<name>.vmdk`.

### On the web UI - Import the OVA

**Virtual Machines** → **Create / Register VM**, for each OVA:

1. *Select creation type*: **Deploy a virtual machine from an OVF or OVA file**.
2. *Select OVF and VMDK files*: name it like the OVA (`tpl-ubuntu-docker`), then drop the `.ova`.
3. *Select storage*: `datastore`.
4. *Deployment options*: network mapping on `VM Network`, disk provisioning **Thin**, **untick Power on automatically**.
5. **Finish**. The upload shows in *Recent tasks*, at the bottom.

### With ovftool

`import_templates.sh` imports every OVA found in `<ova_dir>/*/*.ova`. To import only the templates of a scenario, point it at a folder holding just those:

```bash
ESXI_PASSWORD='...' scenarios/common/Terraform/scripts/esxi/import_templates.sh <esxi_host> [datastore] [ova_dir]
```

**Never power a template on**: it is the base disk of the linked clones, and a template that has booted has run its own first boot.

## 3. Create the vSwitch and the port groups

**Before any VM is powered on**: a VM started while its port group is missing comes up with that NIC disconnected, and stays so across reboots of the guest (`u/D` in `show interfaces` on VyOS). Power it off and on from the ESXi once the port group exists.

In the host client → **Networking**:

1. **Virtual switches** → **Add standard virtual switch**: the vSwitch of the scenario (table above), **with no uplink** (remove *Uplink 1*): the lab only reaches the outside through its border.
2. **Port groups** → **Add port group**, all on that vSwitch, *Security* inherited:

| Port group | VLAN ID | Attached to |
|---|---|---|
| trunk (`airocorp-trunk`, `iticket-trunk`) | **4095** (all VLANs) | border `eth1`, which carries one VIF per group |
| `<group>-<subnet>` (`a380-dmz`, `web-web`) | `<group id> × 100 + <subnet id>` | group router and machines |

The border's `eth0` goes on `VM Network`, the network of the ESXi that leads to the LAN.

airocorp:

| Group | transit | dmz | intra |
|---|---|---|---|
| `a220` | 100 | 101 | 102 |
| `a320` | 200 | 201 | 202 |
| `a330` | 300 | 301 | 302 |
| `a340` | 400 | 401 | 402 |
| `a350` | 500 | 501 | 502 |
| `a380` | 600 | 601 | 602 |

iticket: `web-web`, VLAN 101.

### Other names

The names are written in the vmx (`ethernetN.networkName`): a port group must match exactly, case and dashes included. To use other names, we need to change them before step 1 and generate the vmx again:

| Name | Where |
|---|---|
| vSwitch, trunk port group | `lab_vswitch`, `trunk_portgroup` in `scenarios/<scenario>/terraform/providers/esxi/main.tf` |
| WAN network of the border (`VM Network`) | add `wan_network = "<name>"` to the `module "lab"` block of the same file |
| subnet port groups (`<group>-<subnet>`) | `portgroup` in `scenarios/common/Terraform/modules/topology/networks.tf` (every scenario) |
| VLAN of a subnet | `vlan` in the same file, from the `id` of the group and of the subnet |

For a single network on the day,we can edit the vmx manually:

```bash
sed -i 's/networkName = "VM Network"/networkName = "LAN Lab"/' /tmp/out/$SCENARIO/*/*.vmx
```

## 4. Create the VMs

### With govc: linked clones (evaluation or paid license)

```bash
GOVC_URL=<esxi_host> GOVC_PASSWORD='...' scenarios/common/Terraform/scripts/esxi/clone_vms.sh /tmp/out/$SCENARIO [datastore]
```

For each vmx, the script creates the folder `<vm>`, uploads the vmx without its `scsi0:0` disk, registers it, and attaches the template's disk **as a linked clone** (`govc vm.disk.attach -link=true`), then powers the VM on. About 15 s per VM: only the vmx is sent, the templates already on the datastore are used.

Destroying a clone (`govc vm.destroy <vm>`) only removes its own delta.

### With ovftool (any license)

`ovftool` deploys a vmx with a local copy of the template's disk, extracted from its OVA. It keeps the MACs and guestinfo only with `--exportFlags=mac,extraconfig`:

```bash
tar -xOf tpl-<name>.ova --wildcards '*.vmdk' > /tmp/out/$SCENARIO/<vm>/tpl-<name>.vmdk
```

```bash
ovftool --noSSLVerify --allowExtraConfig --exportFlags=mac,extraconfig -ds=datastore1 -dm=thin --powerOn /tmp/out/$SCENARIO/<vm>/<vm>.vmx 'vi://root@<esxi_host>/'
```

The disk is sent again for every VM (about 2 minutes for 4 GB on a LAN), but comes out thin.

### In the host client (any license)

For each folder of `/tmp/out/<scenario>/`, with the line `gen_vmx.py` printed for it (`<vm>.vmx <- copy tpl-<name>/tpl-<name>.vmdk`):

1. **Storage** → `datastore` → **Datastore browser** → **Create directory**: `<vm>`.
2. Open `tpl-<name>/`, select `tpl-<name>.vmdk` → **Copy** → destination `<vm>/`, **same name** `tpl-<name>.vmdk` (the vmx points at it).
3. Open `<vm>/` → **Upload** → `<vm>.vmx`.
4. Close the browser. **Virtual Machines** → **Create / Register VM** → **Register an existing virtual machine** → `<vm>/<vm>.vmx` → **Finish**.

The host client cannot make linked clones: each copy is a full disk, likely thick.

### Power on and check

`clone_vms.sh` and `ovftool --powerOn` start the VMs as they create them. By hand, power on the border first, then the routers, then the other machines.

Within a minute or two, each VM's page in the host client shows the hostname and addresses reported by the VMware Tools: they must match the vmx. The Windows VMs reboot once at their first boot (Cloudbase-Init renames them).

If a NIC has no address: **Edit settings** → that *Network adapter* → its port group must be the one of the vmx and **Connected** ticked. If the port group was created after the power on, **Power off** then **Power on** (a reboot of the guest is not enough).

With a DHCP WAN, read the address of the border now: its page in the host client, or `show interfaces` on its console (`vyos` / the password of the template).

## 5. Configure with Ansible

From the deployment machine, on the LAN of the border, with the same `SCENARIO`, `TF_WORKSPACE` and `LAB_PROVIDER` as in step 1: the inventory reads the facts from that Terraform state, the ESXi is not contacted.

With a DHCP WAN, we need to give the address of the border to Ansible:

```yaml
# scenarios/<scenario>/ansible/inventory/host_vars/<scenario>-border.yml
ansible_host: <ip>
vyos_wan_subnet: <WAN CIDR> # this is not mandatory but will block the lab machines so they cannot reach the wan subnet (local student subnet)
```

Then the steps of [Deployment.md](Deployment.md#4---populate-vms), in order:

1. [VPN profiles](Deployment.md#vpn-profiles). With a DHCP WAN, add `--endpoint <border address>` because there is no address in the state:

   ```bash
   terraform -chdir=$ROOT output -json lab | uv run --project ../cyberlab cyberlab lab-vpn --output-dir ../Wireguard/$SCENARIO --endpoint 192.168.1.37
   ```

2. The network: border, routers, firewalls, WireGuard ([vyos](Deployment.md#vyos)):

   ```bash
   ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/common/ansible/playbooks/lab_network.yaml
   ```

3. The [admin VPN](Deployment.md#admin-vpn), through which the next playbooks reach the machines:

   ```bash
   sudo install -m 600 ../Wireguard/$SCENARIO/$TF_WORKSPACE/peers/admin/admin01.conf /etc/wireguard/lab-admin.conf
   ```

   ```bash
   sudo wg-quick up lab-admin
   ```

4. The machines (`site.yaml` of the scenario: domains, SQL Server, web application and flags for airocorp, the iTicket stacks for iticket):

   ```bash
   ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/site.yaml
   ```

   Add `--limit 'group_a380,lab_border'` to deploy some groups only.

5. [Close the internet](Deployment.md#close-the-internet):

   ```bash
   ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/common/ansible/playbooks/lab_network.yaml -e vyos_firewall_internet=false
   ```

The machines download packages and Docker images while they are configured: the LAN of the border must let them out to the internet until step 5.

The students then get their profile from `../Wireguard/$SCENARIO/$TF_WORKSPACE/peers/<group>/`.

## 6. Snapshots

The last step: a reset point of the configured lab. `cyberlab snapshots` ([Deployment.md](Deployment.md#snapshot)) needs SSH on the ESXi, and the credentials of `esxi_hosts.<workspace>`, which point to the ESXi of step 1: without SSH, take them with govc (evaluation or paid license) or in the host client.

The names of the VMs of the lab:

```bash
terraform -chdir=$ROOT output -json lab | jq -r '.vms[].name' > /tmp/vms.txt
```

With govc: shut the guests down (a snapshot without the RAM of a running VM is only crash consistent), snapshot, power on:

```bash
export GOVC_URL=<esxi_host> GOVC_USERNAME=root GOVC_PASSWORD='...' GOVC_INSECURE=1
```

```bash
for vm in $(cat /tmp/vms.txt); do govc vm.power -s "$vm"; done
```

`govc vm.power -s` returns at once: wait until every VM is off, a snapshot of a VM still shutting down is refused:

```bash
while govc vm.info $(cat /tmp/vms.txt) | grep -q poweredOn; do sleep 5; done
```

```bash
for vm in $(cat /tmp/vms.txt); do govc snapshot.create -vm "$vm" base && govc vm.power -on "$vm"; done
```

To reset a machine, or every machine but the border:

```bash
govc snapshot.revert -vm a380-wks01 base && govc vm.power -on a380-wks01
```

```bash
for vm in $(grep -v -- '-border$' /tmp/vms.txt); do govc snapshot.revert -vm "$vm" base && govc vm.power -on "$vm"; done
```

Leave the border out of a revert: it would lose the WireGuard peers added since the snapshot.

In the host client: power the VMs off, then for each one **Actions** → **Snapshots** → **Take snapshot**, name `base`, without the memory. **Restore snapshot** in the same menu to reset it.

The delta of a snapshot grows while the lab runs: the free space on the datastore goes down until the next revert.

## Delete a lab

With govc: `govc vm.destroy <vm>` for each VM of `/tmp/vms.txt`. In the host client: select its VMs → **Power off** → **Delete**. Either removes the folder `<vm>/` with its delta or copied disk; the templates stay. Remove then the port groups and the vSwitch in **Networking**, if nothing else uses them.

## When the templates change

`scripts/esxi/templates/*.vmx` only depend on the template's hardware (disk name, controller, hardware version 19, that is ESXi 7.0 U2 or later). Fetch them again from the datastore (`tpl-<name>/tpl-<name>.vmx`) if a Packer template's hardware changes. What is installed in a template changes nothing here, but the clones of an old template keep its disk: delete them before importing the new one.
