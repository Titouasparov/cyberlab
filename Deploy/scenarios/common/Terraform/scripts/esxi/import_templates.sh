#!/usr/bin/env bash
set -euo pipefail

HOST=${1:?usage: $0 <esxi_host> [datastore] [ova_dir]}
DS=${2:-datastore1}
OVA_DIR=${3:-$(dirname "$0")/../../../../../packer/output}
USER=${ESXI_USER:-root}
[ -n "${ESXI_PASSWORD:-}" ] || read -rsp "Password for $USER@$HOST: " ESXI_PASSWORD && echo
PASS=$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$ESXI_PASSWORD")

for ova in "$OVA_DIR"/*/*.ova; do
  name=$(basename "$ova" .ova)
  echo "== $name"
  ovftool --noSSLVerify --acceptAllEulas -ds="$DS" -dm=thin -nw="VM Network" \
    --name="$name" "$ova" "vi://$USER:$PASS@$HOST/"
done