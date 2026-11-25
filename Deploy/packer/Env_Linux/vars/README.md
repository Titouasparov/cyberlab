# Build variables

Three layers, stacked in this order on the `packer build` command line. Packer merges the
`-var-file` it is given and keeps the last value of each variable, so each layer only says what the
one above it cannot know.

```
<family>/common.pkrvars.hcl             the OS: install sequence, build account, firmware
<family>/<provider>/common.pkrvars.hcl  the build machine: ISO, network, storage
<family>/templates/<name>.pkrvars.hcl   what the template is: its name, its index, its scripts
```

```bash
packer build -only="ubuntu.vmware-iso.base-linux" \
  -var-file=packer/Env_Linux/vars/ubuntu/common.pkrvars.hcl \
  -var-file=packer/Env_Linux/vars/ubuntu/vmware/common.pkrvars.hcl \
  -var-file=packer/Env_Linux/vars/ubuntu/templates/web.pkrvars.hcl \
  packer/Env_Linux
```

A template file holds three lines, never a number to pick twice: `template_index` is what the
Proxmox VM id and the VMware build address are derived from, in `sources.pkr.hcl`. Either can still
be set outright, which is how the VyOS template keeps the id 400 it was first built with.

Adding a template to a family is one file in `templates/`. Adding a family is the three layers.

## What goes where

A runtime that is slow to install, identical for every lab and wanted with the internet closed goes
in the image, through `provision_scripts` and a script of `../scripts`. The applications, their
databases, their content, the flags and every password stay in Ansible: they change often, differ
per deployment, and must not sit in an image shared between labs.

## ISOs

A VMware build reads its ISO from `packer/isos`, as a path relative to `Deploy` — the directory the
`packer build` commands of `Deployment.md` are run from. The ISOs themselves are gitignored, so that
directory holds symbolic links to wherever they really are:

```bash
ln -s ~/vyos-build/build/vyos-999.202611030907-generic-amd64.iso packer/isos/
```

A Proxmox build does not use it: its ISO is uploaded to the Proxmox storage and named
`local:iso/<file>`.

