# Build

```bash
git clone https://github.com/vyos/vyos-build
cd vyos-build
cp data/build-flavors/generic.toml data/build-flavors/custom.toml
echo 'packages = ["qemu-guest-agent","cloud-init"]' >> data/build-flavors/custom.toml
```

```bash
docker run --rm --privileged -v $(pwd):/vyos -w /vyos vyos/vyos-build:rolling sudo ./build-vyos-image --architecture amd64 --build-by "j.randomhacker@vyos.io" custom
```

The iso is in `build/*.iso`

Copy the iso to proxmox and:

1. build the template

```bash
packer build -var-file=".\tpl-vyos-server.pkvars.hcl" -var-file="..\common\common.pkrvars.hcl" .
```

2. clone it

```bash
terraform apply -var-file="..\global.tfvars"
```

# Configure

With ansible.
Set a ssh config file and set the proxmox jump. SSH keys are added during the cloud init process on vyos.

```bash
Host vyos
    HostName 10.10.0.1
    User vyos
    IdentityFile ~/.ssh/vyos
    ProxyJump proxmox
Host proxmox
    Hostname 192.168.1.20
    User root
    IdentityFile ~/.ssh/id_ed25519
```

Run ansible

```bash
ANSIBLE_CONFIG=./ansible.cfg uv run --from ansible-core --with libssh ansible-playbook playbook.yml
```

# Interfaces

Set description

```bash
set interfaces ethernet <ifname> description <description>
```

Set address

```bash
set interfaces ethernet <ifname> address <add>
```

Show interfaces

```bash
show interfaces
```

Set up interfaces vlan aware:

```bash
set interffaces ethernet <ifname> vif <tag> mtu '1496'
```

# DHCP

Set up dhcp default router (gateaway)

```bash
set service dhcp-server shared-network-name <name> subnet <subnet> option default-router <address>
```

DHCP range

```bash
set service dhcp-server shared-network-name <name> subnet <subnet> range <n> start <address>
set service dhcp-server shared-network-name <name> subnet <subnet> range <n> stop <address>
```

# DNS

Set up DNS for a specific  subnet

```bash
set service dhcp-server shared-network-name <name> subnet <subnet> option name-server <address>
```

Set up global dns:

```bash
set system name-server <ip>
```

# Gateaway

set gateaway

```bash
set protocols static route 0.0.0.0/0 next-hop <addr>
```

# NTP

Set ntp server (for time sync):

```bash
set service ntp server 0.pool.ntp.org
set service ntp server 1.pool.ntp.org
set service ntp server 2.pool.ntp.org
```

# Firewall

```bash
set firewall <type> <chain> <table> <rule>
```

> drop by default

```bash
set firewall ipv4 input filter default-action drop
```

example:
![[Pasted image 20261012213840.png]]

> [!Warning] Running a command in a conf mode : prefix with run
> 
> 
# Wireguard

```bash
run generate pki wireguard key-pair install interface wg0
set interfaces wireguard wg0 address <address>

run generate wireguard client-config admin interface wg0 server 10.10.0.1 address 10.10.100.1
#or
run generate pki wireguard ...

set interfaces wireguard wg0 peer admin allowed-ips '10.10.100.1/32'
set interfaces wireguard wg0 peer admin public-key 'HTDw61Lh1nhJqqIuj2Y2gXrsDp2jPN3Y8WAF4tAXIEc='
```
