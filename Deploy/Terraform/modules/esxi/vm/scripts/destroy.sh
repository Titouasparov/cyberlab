#!/bin/sh
# Runs on the ESXi (busybox sh). Usage: destroy.sh <vm name> <datastore>
set -eu

NAME="$1"
DST="/vmfs/volumes/$2/$NAME"

VMID=$(vim-cmd vmsvc/getallvms | awk -v name="$NAME" '$2 == name { print $1 }')

if [ -n "$VMID" ]; then
  vim-cmd vmsvc/power.off "$VMID" >/dev/null 2>&1 || true
  vim-cmd vmsvc/destroy "$VMID"
fi

# vmsvc/destroy removes the directory, except after a clone that failed before being registered
rm -rf "$DST"
