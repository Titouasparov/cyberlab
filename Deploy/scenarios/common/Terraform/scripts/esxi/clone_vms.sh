#!/usr/bin/env bash
# Creates every VM from the vmx written by gen_vmx.py, as a linked clone of the template imported by
# import_templates.sh: the VM gets a delta disk whose parent is the template's disk, so nothing but
# the vmx leaves this machine, and each clone only takes the space it writes. A plain copy of the
# disk (govc datastore.cp) would come out thick, at its full size (60 GB for the Windows templates).
#
# The templates must then stay as they are: never power them on, edit or delete them while a clone
# exists. Destroying a clone only removes its own delta.
#
# Needs an ESXi whose API accepts writes (evaluation mode or a paid license, not the free one), and
# the port groups named in the vmx.
# Usage: GOVC_URL=<esxi_host> [GOVC_USERNAME=root] [GOVC_PASSWORD=...] ./clone_vms.sh <vmx_dir> [datastore]
set -euo pipefail

VMX_DIR=${1:?usage: $0 <vmx_dir> [datastore]}
DS=${2:-datastore1}
: "${GOVC_URL:?set GOVC_URL to the ESXi host}"
export GOVC_USERNAME=${GOVC_USERNAME:-root} GOVC_INSECURE=${GOVC_INSECURE:-1}
if [ -z "${GOVC_PASSWORD:-}" ]; then
  read -rsp "Password for $GOVC_USERNAME@$GOVC_URL: " GOVC_PASSWORD && echo
  export GOVC_PASSWORD
fi

for vmx in "$VMX_DIR"/*/*.vmx; do
  name=$(basename "$vmx" .vmx)
  # The template is the disk the vmx points at: scsi0:0.fileName = "tpl-xxx.vmdk"
  tpl=$(sed -n 's/^scsi0:0\.fileName = "\(.*\)\.vmdk"$/\1/p' "$vmx")
  [ -n "$tpl" ] || { echo "$name: no scsi0:0 disk in $vmx" >&2; exit 1; }

  echo "== $name (linked to $tpl)"
  govc datastore.mkdir -ds="$DS" "$name"
  # Registered without its disk (the scsi0 controller stays), which is then attached as a delta
  # of the template's disk on scsi0:0
  grep -v '^scsi0:0\.' "$vmx" | govc datastore.upload -ds="$DS" - "$name/$name.vmx"
  govc vm.register -ds="$DS" "$name/$name.vmx"
  govc vm.disk.attach -vm "$name" -ds="$DS" -disk "$tpl/$tpl.vmdk" -link=true
  govc vm.power -on "$name"
done
