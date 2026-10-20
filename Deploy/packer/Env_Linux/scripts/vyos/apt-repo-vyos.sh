#!/bin/bash

set -e
set -x

if [[ "${CLOUD_INIT}" != "vyos" ]]; then
    echo "$0 - info: cloud_init not vyos, skipping"
    exit 0
fi

if [[ "$VYOS_RELEASE" == "equuleus" ]]; then
    # Debian 11 (Bullseye) pour VyOS 1.3
    echo "deb http://deb.debian.org/debian bullseye main contrib non-free" > /etc/apt/sources.list.d/debian.list
    echo "deb http://security.debian.org/debian-security bullseye-security main contrib non-free" >> /etc/apt/sources.list.d/debian.list

elif [[ "$VYOS_RELEASE" == "current" || "$VYOS_RELEASE" == "sagitta" || "$VYOS_RELEASE" == "circinus" ]]; then
    # Debian 12 (Bookworm) pour VyOS 1.4 et 1.5
    echo "deb http://deb.debian.org/debian bookworm main contrib non-free" > /etc/apt/sources.list.d/debian.list
    echo "deb http://security.debian.org/debian-security bookworm-security main contrib non-free" >> /etc/apt/sources.list.d/debian.list

else
    echo "vyos version unsupported, get github repo, fork and send a pull request"
    exit 1
fi

# # set debian list according VYOS_VERSION_MAIN
# if [[ "$VYOS_RELEASE" == "equuleus" ]]; then
#     debian_list_url="http://${PACKER_HTTP_IP}:${PACKER_HTTP_PORT}/debian_11-vyos.list"
# elif [[ "$VYOS_RELEASE" == "current" || "$VYOS_RELEASE" == "sagitta" || "$VYOS_RELEASE" == "circinus" ]]; then
#     debian_list_url="http://${PACKER_HTTP_IP}:${PACKER_HTTP_PORT}/debian_12-vyos.list"
# else
#     echo "vyos version unsupported, get github repo, fork and send a pull request"
#     exit 1
# fi

# tmp_file=$(mktemp)

# wget -O "$tmp_file" "$debian_list_url" || { echo "cant download debian.list from packer http repo"; exit 1; }

# mv "$tmp_file" /etc/apt/sources.list.d/debian.list

apt update