# Deployment steps

Multi-group lab on ESXi or Proxmox: see [Terraform/Lab.md](Terraform/Lab.md). The steps below describe the single lab on Proxmox.



TODO

port forwarding for vpn on proxmox
## Prerequisite

Add your ssh key to authorized_keys on the proxmox instance

## 1 - Network

```bash
cd "Deploy/Terraform/01-network"
terraform apply -var-file="../global.tfvars"
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/01-network/ apply -var-file="vars/vlan_setup.tfvars" -var-file=/tmp/vars.json && rm /tmp/vars.json
```

Takes as argument

- Zone name
- Different vnets
  - subnets
  - vlans interfaces to add to proxmox host if needed
  - host_untagged_address = address of the host on that vnet if needed (gateway works too) It will

1. Install dnsmask
2. create one sdn zone with
   - One vnet for management 10.10.0.0/24
     - With snat
   - One vnet for dmz 10.20.0.0/24
   - One vnet for intra 10.30.0.0/24

## 2 - Router

Build the template
```bash
packer build -var-file="../common/common.pkrvars.hcl" -var-file="tpl-vyos-server.pkvars.hcl" .
```
with sops (allows for encrypting secrets and using shared sensitive variables)
```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -var-file=/tmp/vars.json -var-file="packer/Env_Linux/tpl-vyos-server.pkrvars.hcl" -only="vyos-server.proxmox-iso.base-linux" packer/Env_Linux/ && rm /tmp/vars.json
```


Clone the template and initial configuration with cloud init

```bash
cd "Deploy/Terraform/02-router"
terraform apply -var-file="../global.tfvars"
```
with sops:
```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/02-router apply -var-file=/tmp/vars.json && rm /tmp/vars.json
```

This will :

- create the vyos vm from the packer template
- set the interfaces (vnmgmt, vndmz and vnintra)
- provide the cloud init file that:
  - enable ssh
  - add static route for gateway
  - add static ip address 10.10.0.1 to eth0

```bash
cd Deploy/ansible/
```

Generate wg configuration files:
```bash
uv run cyberlab wg \
--server-interface wg0 \
--peer-subnet 10.100.0.0/24 \
--server-address 10.100.0.1/20 \
--server-port 51820 \
--peer-port 4444 \
--peer-endpoint-ip 192.168.1.20 \
--peer-num-peers 1 \
--peer-allowed-ips "10.0.0.0/8" \
--server-output-dir ../Wireguard/ \
--reset-peers
  
uv run cyberlab wg \
--server-interface wg0 \
--peer-subnet 10.100.10.0/24 \
--server-address 10.100.0.1/20 \
--server-port 51820 \
--peer-port 4444 \
--peer-endpoint-ip 192.168.1.20 \
--peer-num-peers 4 \
--peer-allowed-ips "10.0.0.0/8" \
--server-output-dir ../Wireguard/
```

This will output:
- Peers directory with 1 subdir per subnet => peers conf
- Server directory with a var.json for ansible

deploy the configuration:
```bash
ANSIBLE_CONFIG=./ansible.cfg uvx --from ansible-core --with ansible-pylibssh ansible-playbook playbooks/vyos.yaml
```
with sops:
```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook ansible/playbooks/vyos.yaml \
  -e "$(sops --output-type json -d secrets.enc.yaml)" \
  -e "@../Wireguard/server/vars.json"
```

To connect via proxmox with port forwarding
```bash
iptables -t nat -A PREROUTING -p udp --dport 4444 -j DNAT --to-destination 10.10.0.1:51820
```
# 4 - VMs

## Build templates

Run packer for DC:
```bash
packer build  -var-file="..\common\common.pkrvars.hcl" -var-file=".\tpl-dc-server.pkrvars.hcl" .
```

Packer for ubuntu:
```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && packer build -var-file=/tmp/vars.json -var-file="packer/Env_Linux/tpl-ubuntu-server.pkrvars.hcl" -only="ubuntu-server.proxmox-iso.base-linux" packer/Env_Linux/ && rm /tmp/vars.json
```


## Clone VMs

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/03-vms apply -var-file=/tmp/vars.json && rm /tmp/vars.json
```