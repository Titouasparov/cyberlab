# Lab multi-groupes (ESXi et Proxmox)

Déploie un lab identique par groupe d'étudiants, derrière un VyOS de bordure qui porte le VPN.

```
Élève ── WireGuard ── border (WAN + trunk VLAN 4095)
                        ├─ VLAN 100 transit ── alpha-router ── VLAN 120 dmz, VLAN 130 intra
                        └─ VLAN 200 transit ── bravo-router ── VLAN 220 dmz, VLAN 230 intra
```

## Configuration

Tout se décrit dans `scenarios/<nom>/` et vaut pour les deux hyperviseurs :

- `groups.json` : les groupes, leur `id` et leur nombre d'élèves
- `lab.json` : les subnets, les machines et le `subrouter` d'un lab

L'`id` d'un groupe, d'un subnet ou d'une machine ne doit pas changer une fois déployé : les adresses et les VLAN en dépendent.

Le `role` d'une machine (`web`, `airocorp_dc`, `airocorp_sql`…) correspond à ses groupes Ansible dans `lab_roles.json` : un groupe de rôle (`mssql_servers`, `workstations`…) et un groupe de domaine (`airocorp_domain`, `airocorp_domain_members`). Les groupes parents sont dans `inventory/groups.yaml`, écrit à la main ; pour viser le SQL d'un domaine : `mssql_servers:&airocorp_domain`.

Chaque interface d'une machine (`interfaces`) a trois modes :

- `{ "subnet": "intra", "host": 50 }` : adresse statique `.50`
- `{ "subnet": "intra", "host": 50, "dhcp": true }` : l'OS est en DHCP et le routeur lui réserve toujours `.50` (réservation sur la MAC, fixée par Terraform)
- `{ "subnet": "intra", "dhcp": true }` : bail pris dans la plage DHCP du subnet. L'adresse n'est connue qu'au démarrage : pas d'`ansible_host`, et la machine n'a pas internet pendant le déploiement

Le subnet doit avoir une plage `dhcp` pour les deux derniers modes, et un `host` doit rester hors de cette plage.

## Machines identiques

Le `count` d'une machine la déploie plusieurs fois dans chaque groupe : `"web": { "count": 3, "id": 10, "host": 10 }` donne `web01`, `web02` et `web03`. Les instances prennent les `id` et les `host` statiques qui suivent celui de la première, donc une machine en `count` N réserve les ids `id` à `id + N - 1` et les hôtes `host` à `host + N - 1` : la machine suivante doit commencer après eux, et Terraform refuse deux ids identiques après expansion. Sans `count`, la machine garde le nom de son entrée dans `lab.json`.

Les N instances partagent le même `role`, donc le même groupe Ansible : rien à déclarer dans `lab_roles.json`.

## Groupes par hyperviseur

Un groupe peut porter un `workspaces` dans `groups.json` : la liste des workspaces Terraform — un par hyperviseur ESXi — où il est déployé. Sans l'attribut, le groupe est déployé partout, ce qui reste le défaut.

Sur Proxmox il n'y a pas de workspace : le root garde le seul état `default`. Un groupe restreint aux workspaces ESXi n'y est donc **pas** déployé. Pour l'avoir sur les deux hyperviseurs, ajouter `"default"` à sa liste — ou retirer l'attribut, qui le déploie partout.

L'`id` ne bouge pas : laisser un groupe hors d'un workspace y laisse sa plage d'adresses inoccupée au lieu de renuméroter les autres. Les profils VPN générés par `cyberlab lab-vpn` suivent le workspace courant, donc il faut une génération par hyperviseur.

Côté Proxmox il n'existe qu'un workspace, `default` : un groupe restreint à `esxi1` n'y sera pas déployé, il faut écrire `["esxi1", "default"]` pour les deux. Un workspace où aucun groupe n'est déployé est refusé au plan, ce qui attrape un nom de workspace mal orthographié.

## Qui fait quoi

- **Terraform** crée les réseaux et les VM, avec une config VyOS minimale pour qu'Ansible puisse se connecter : hostname, IP de la première interface, route par défaut et SSH par clé. Il expose ensuite les faits (`terraform output -json lab`).
- **Le plugin d'inventaire** (`scenarios/common/ansible/inventory_plugins/lab.py`, via `ansible/inventory/tf_inventory.yaml`) relit ces faits à chaque exécution d'Ansible et construit l'inventaire en mémoire : groupes des machines, variables des VyOS, identifiants des machines et proxy SSH des routeurs.
- **Ansible** configure le reste : sous-interfaces et routes de la bordure, NAT, interfaces et DHCP des routeurs, WireGuard et pare-feu.

| Élément | Règle | Exemple (groupe 2, subnet 20) |
|---|---|---|
| Plage du groupe | `10.<G*10>.0.0/16` | `10.20.0.0/16` |
| Subnet | `10.<G*10>.<S>.0/24` | `10.20.20.0/24` |
| Passerelle | `.1` (routeur du groupe) | `10.20.20.1` |
| Transit | `10.<G*10>.0.0/24`, routeur `.1`, bordure `.254` | `10.20.0.0/24` |
| VLAN | `G*100 + S` | `220` |
| VPN élève | `172.16.<G>.<n>/32` | `172.16.2.3/32` |
| ID de VM | `10000 + G*100 + machine` (+ l'index de l'instance, avec `count`) | `10210` |
| Passerelle sans `subrouter` | `.1`, portée par la bordure | `10.20.20.1` |
| MAC | `00:50:56:xx:xx:xx`, hachée depuis `<workspace>/<nom de VM>/<index de NIC>` | `00:50:56:12:ab:cd` |

Limites : 24 groupes, 9 subnets par lab, ids de subnet et de machine jusqu'à 99.

Le workspace entre dans le calcul des MAC parce que deux hyperviseurs partagent le WAN : sans lui, leurs bordures — toutes deux nommées `border` — prendraient la même MAC. Renommer un workspace change donc les MAC et recrée ses VM.

Seule la bordure est sur le trunk. Les routeurs de lab ont une carte réseau par subnet : un routeur compromis ne doit pas pouvoir atteindre les VLAN des autres groupes.

## Lab sans routeur

`"subrouter": false` dans `lab.json` supprime les routeurs de lab. La bordure devient la passerelle de chaque groupe : elle porte le `.1` du subnet sur sa VIF du trunk, y sert le DHCP et le NAT, et il n'y a plus de subnet de transit.

```
Élève ── WireGuard ── border (WAN + trunk VLAN 4095)
                        ├─ VLAN 120 ── alpha lab (bordure en 10.10.20.1)
                        └─ VLAN 220 ── bravo lab (bordure en 10.20.20.1)
```

C'est le mode des labs simples : des machines sur un ou plusieurs subnets, dupliquées par groupe.

Un tel lab peut avoir **plusieurs subnets**, chacun avec ses machines. Les VIF d'un groupe entrent toutes dans **sa** zone sur la bordure, et VyOS laisse passer le trafic interne à une zone : les subnets d'un groupe se voient donc tous, sans aucune règle à écrire. En conséquence `students_can_reach` et `allowed_flows` sont refusés par Terraform sans routeur — rien ne les appliquerait — et un étudiant connecté au VPN atteint tous les subnets de son groupe.

C'est l'arbitrage du mode plat : on échange le cloisonnement interne contre la suppression des routeurs de groupe. Un TP qui a besoin qu'un subnet ne voie pas l'autre a besoin d'un routeur, qui est le seul endroit où cette politique est décrite.

L'isolation entre groupes, elle, ne change pas : chaque groupe garde son VLAN, sa zone sur la bordure et son subnet VPN, et deux zones sans couple de règles ne se parlent pas.

Un subnet `management` reste réservé au mode avec routeur : ses flux sont dérivés des interfaces du routeur, et Terraform le refuse sans lui.

L'isolation entre groupes ne change pas : chaque groupe garde son VLAN, sa zone sur la bordure et son subnet VPN.

La coupure d'internet après déploiement reste assurée, par la bordure cette fois, dans la chaîne `FLAT-TO-WAN`.

Le `subrouter` d'un lab déjà déployé ne doit pas changer : il change la passerelle des machines, donc **recrée les VM**. La bordure, elle, n'est pas touchée.

## Prérequis

- `ovftool` et un client `ssh` sur la machine qui lance Terraform
- ESXi : SSH activé. Terraform essaie ta clé (`/etc/ssh/keys-root/authorized_keys`), puis `esxi.password` de `secrets.enc.yaml`
- À adapter : `admin_password` (compte admin des machines Linux et Windows) dans `scenarios/<nom>/lab.json`, `datastore` et `border_wan` dans `esxi/*/variables.auto.tfvars`, `templates` et `border_wan` dans `proxmox/02-vms/variables.auto.tfvars` (sans `border_wan`, le WAN de la bordure est en DHCP)

Les commandes suivantes se lancent depuis `Deploy/`. Chacune déchiffre les secrets dans un fichier temporaire, comme dans le `Readme.md`.

## Déploiement ESXi

1. Construire les OVA avec Packer (`Deploy/packer`).

2. Importer les OVA une seule fois. Cette racine n'utilise que `VM Network`, elle ne dépend pas du vSwitch du lab :

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/common/Terraform/providers/esxi/templates apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

3. Créer le vSwitch, les port groups et cloner toutes les VM : sur ESXi, les réseaux et les VM partagent une seule racine. Les disques sont copiés sur l'ESXi avec `vmkfstools`, sans passer par ta machine. `-parallelism` limite les copies simultanées :

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -parallelism=4 -var-file=/tmp/vars.json; rm /tmp/vars.json
```

Changer le CPU, la mémoire, une carte réseau ou la configuration `cloud-init` d'une VM la **recrée** : ces changements ne s'appliquent pas à chaud. En pratique :

- **Ajouter un groupe** crée ses VM et ne touche pas à la bordure : il suffit de relancer Ansible.
- **Ajouter un subnet** ajoute une carte réseau à chaque routeur de lab, qui est donc recréé. Relance ensuite Ansible. La bordure et le VPN ne sont pas touchés.

## Déploiement Proxmox

Ces stacks créent leur propre zone (`cyblab`) et leur propre bridge (`vmbrcyb`) : elles cohabitent avec `01-network`, `02-router` et `03-vms`, qui n'ont pas été modifiés.

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/01-network apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/proxmox/02-vms apply -var-file=/tmp/vars.json; rm /tmp/vars.json
```

Sur Proxmox, seule la première carte réseau d'une machine reçoit une IP.

## Configuration du réseau et du VPN

Voir l'étape « Populate VMs » de [Deployment.md](../Deployment.md).

## État actuel

Le pare-feu reste ouvert : les profils limitent les routes côté client à la plage du groupe, mais un élève peut les modifier et rien ne l'empêche d'atteindre un autre groupe. Le filtrage par source (`172.16.<G>.0/24` vers `10.<G*10>.0.0/16`) reste à ajouter dans `vyos_firewall`.

## Tests

```bash
terraform -chdir=scenarios/common/Terraform/modules/topology init && terraform -chdir=scenarios/common/Terraform/modules/topology test
```
