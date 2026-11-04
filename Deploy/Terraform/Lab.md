# Lab multi-groupes (ESXi et Proxmox)

Déploie un lab identique par groupe d'étudiants, derrière un VyOS de bordure qui porte le VPN.

```
Élève ── WireGuard ── border (WAN + trunk VLAN 4095)
                        ├─ VLAN 100 transit ── alpha-router ── VLAN 120 dmz, VLAN 130 intra
                        └─ VLAN 200 transit ── bravo-router ── VLAN 220 dmz, VLAN 230 intra
```

## Configuration

Tout se décrit dans `lab-config/` et vaut pour les deux hyperviseurs :

- `groups.json` : les groupes, leur `id` et leur nombre d'élèves
- `lab.json` : les subnets et les machines d'un lab

L'`id` d'un groupe, d'un subnet ou d'une machine ne doit pas changer une fois déployé : les adresses et les VLAN en dépendent.

Le `role` d'une machine (`web`, `dc`, `sql`) correspond à ses groupes Ansible dans `ansible/lab_roles.json`.

## Qui fait quoi

- **Terraform** crée les réseaux et les VM, avec une config VyOS minimale pour qu'Ansible puisse se connecter : hostname, IP de la première interface, route par défaut et SSH par clé. Il expose ensuite les faits (`terraform output -json lab`).
- **`cyberlab inventory`** transforme ces faits en inventaire Ansible, et écrit les variables des VyOS dans `host_vars/<vm>.json`, ainsi que les identifiants des machines et le proxy SSH des routeurs dans `group_vars/<groupe>.json`.
- **Ansible** configure le reste : sous-interfaces et routes de la bordure, NAT, interfaces et DHCP des routeurs, WireGuard et pare-feu.

| Élément | Règle | Exemple (groupe 2, subnet 20) |
|---|---|---|
| Plage du groupe | `10.<G*10>.0.0/16` | `10.20.0.0/16` |
| Subnet | `10.<G*10>.<S>.0/24` | `10.20.20.0/24` |
| Passerelle | `.1` (routeur du groupe) | `10.20.20.1` |
| Transit | `10.<G*10>.0.0/24`, routeur `.1`, bordure `.254` | `10.20.0.0/24` |
| VLAN | `G*100 + S` | `220` |
| VPN élève | `172.16.<G>.<n>/32` | `172.16.2.3/32` |
| ID de VM | `10000 + G*100 + machine` | `10210` |

Limites : 24 groupes, 9 subnets par lab, ids de subnet et de machine jusqu'à 99.

Seule la bordure est sur le trunk. Les routeurs de lab ont une carte réseau par subnet : un routeur compromis ne doit pas pouvoir atteindre les VLAN des autres groupes.

## Prérequis

- `ovftool` et un client `ssh` sur la machine qui lance Terraform
- ESXi : SSH activé. Terraform essaie ta clé (`/etc/ssh/keys-root/authorized_keys`), puis `esxi.password` de `secrets.enc.yaml`
- À adapter : `border.wan_address`, `wan_gateway` et `admin_password` (compte admin des machines Linux et Windows) dans `lab.json`, `datastore` dans `esxi/*/variables.auto.tfvars`, `templates` dans `proxmox/02-vms/variables.auto.tfvars`

Les commandes suivantes se lancent depuis `Deploy/`. Chacune déchiffre les secrets dans un fichier temporaire, comme dans le `Readme.md`.

## Déploiement ESXi

1. Construire les OVA avec Packer (`Deploy/packer`).

2. Créer le vSwitch et les port groups :

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/01-network apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

3. Importer les OVA une seule fois :

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/02-templates apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

4. Cloner toutes les VM. Les disques sont copiés sur l'ESXi avec `vmkfstools`, sans passer par ta machine. `-parallelism` limite les copies simultanées :

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/esxi/03-vms apply -parallelism=4 -var-file=/tmp/vars.json; rm /tmp/vars.json
```

Changer le CPU, la mémoire, une carte réseau ou la configuration `cloud-init` d'une VM la **recrée** : ces changements ne s'appliquent pas à chaud. En pratique :

- **Ajouter un groupe** crée ses VM et ne touche pas à la bordure : il suffit de relancer Ansible.
- **Ajouter un subnet** ajoute une carte réseau à chaque routeur de lab, qui est donc recréé. Relance ensuite Ansible. La bordure et le VPN ne sont pas touchés.

## Déploiement Proxmox

Ces stacks créent leur propre zone (`cyblab`) et leur propre bridge (`vmbrcyb`) : elles cohabitent avec `01-network`, `02-router` et `03-vms`, qui n'ont pas été modifiés.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/proxmox/01-network apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=Terraform/proxmox/02-vms apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

Sur Proxmox, seule la première carte réseau d'une machine reçoit une IP.

## Configuration du réseau et du VPN

1. Générer l'inventaire, après chaque `apply` (remplacer `esxi/03-vms` et `lab-esxi` par `proxmox/02-vms` et `lab-proxmox` sur Proxmox) :

```bash
terraform -chdir=Terraform/esxi/03-vms output -json lab | uv run --project ../cyberlab cyberlab inventory --roles-file ansible/lab_roles.json --output ansible/inventory/lab-esxi.json
```

Chaque génération remplace tous les `*.json` de `group_vars` et `host_vars`, et ne touche pas aux fichiers YAML écrits à la main. Ansible ne charge qu'un fichier par nom : un même groupe ne peut pas avoir à la fois un `.yaml` et un `.json`. ESXi et Proxmox partagent ce dossier : régénère l'inventaire quand tu passes de l'un à l'autre.

2. Générer un profil par élève. Relancer la commande conserve les clés existantes, ajoute les nouveaux élèves et révoque ceux qui ont été retirés de `groups.json`. Les profils sont dans `Wireguard/lab/peers/<groupe>/`.

```bash
uv run --project ../cyberlab cyberlab lab-vpn --groups-file Terraform/lab-config/groups.json --endpoint <IP_WAN_BORDURE> --output-dir ../Wireguard/lab
```

3. Configurer la bordure, puis les routeurs de lab :

```bash
ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/lab-esxi.json ansible/playbooks/lab_network.yaml -e "@../Wireguard/lab/server/vars.json"
```

Les routeurs de lab ne sont joignables qu'à travers la bordure, et tant que ce playbook n'a pas configuré ses sous-interfaces. L'authentification se fait par clé SSH, donc ta clé doit être chargée dans ton agent.

## État actuel

Le pare-feu reste ouvert : les profils limitent les routes côté client à la plage du groupe, mais un élève peut les modifier et rien ne l'empêche d'atteindre un autre groupe. Le filtrage par source (`172.16.<G>.0/24` vers `10.<G*10>.0.0/16`) reste à ajouter dans `vyos_firewall`.

## Tests

```bash
terraform -chdir=Terraform/modules/topology init && terraform -chdir=Terraform/modules/topology test
```
