#!/bin/bash
# Runtimes of the Docker scenarios: the engine, the compose plugin, and the images a lab needs.
# Pre-pulling the images is the point of this template: a `docker pull` at deployment time wants
# the internet open, takes minutes per machine and follows a moving tag.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends ca-certificates curl gnupg

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list

apt-get update
apt-get install -y --no-install-recommends \
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# The SDK the community.docker modules of Ansible talk to the engine with. Installing it by pip at
# deployment time would want the internet open, and Ubuntu refuses a pip install outside a venv.
# The interpreter itself comes from scripts/ubuntu/python.sh, listed before this one
apt-get install -y --no-install-recommends python3-docker

systemctl enable docker

# The images of the labs, pinned by digest-bearing tags rather than :latest, so a template rebuilt
# in six months still carries the same ones. Add what a scenario needs here
for image in \
  "alpine:3.21" \
  "nginx:1.27-alpine" \
  "mariadb:11.4" \
  ; do
  docker pull "$image"
done

docker image ls
docker --version
python3 --version
python3 -c 'import docker; print("docker SDK", docker.__version__)'
