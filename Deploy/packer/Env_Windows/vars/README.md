# Build variables

Same three layers as `../../Env_Linux/vars`, stacked in this order on the `packer build` command
line. Packer merges the `-var-file` it is given and keeps the last value of each variable, so each
layer only says what the one above it cannot know.

```
<family>/common.pkrvars.hcl             the OS: answer files, build account, specs
<family>/<provider>/common.pkrvars.hcl  the build machine: ISO, network, storage, guest type
<family>/templates/<name>.pkrvars.hcl   what the template is: its name, its Proxmox id, its scripts
```

```bash
packer build -only="windows.proxmox-iso.base-windows" \
  -var-file=packer/Env_Windows/vars/winserver2022/common.pkrvars.hcl \
  -var-file=packer/Env_Windows/vars/winserver2022/proxmox/common.pkrvars.hcl \
  -var-file=packer/Env_Windows/vars/winserver2022/templates/mssql.pkrvars.hcl \
  -var-file=/tmp/vars.json packer/Env_Windows
```

Unlike the Linux families, a Windows template keeps its `vm_id` written out: the ids were not
allocated in a sequence, and the VMware builds find their VM in the DHCP leases rather than on a
derived address. `script_directory` is the only other thing a template says — the directory of
`../scripts` its role is built from.

Adding a template to a family is one file in `templates/`. Adding a family is the three layers.

## ISOs

A VMware build reads its ISO from `packer/isos`, as a path relative to `Deploy`. The ISOs are
gitignored, so that directory holds symbolic links to wherever they really are. A Proxmox build
names its own, uploaded to the Proxmox storage, as `local:iso/<file>`.
