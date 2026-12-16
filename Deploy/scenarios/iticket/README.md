# iticket

A single `web` subnet holding `count` Ubuntu hosts (`web01`, `web02`, ...). Each host runs
`webapp_number` copies of the iTicket stack in Docker (`iticket_lab1`, `iticket_lab2`, ...), and
nginx serves an exposed `.git` (`docker/labgit`) whose history still holds the deleted `.env`.

As shipped: one group (`web`, 18 students in `groups.json`), 2 hosts (`web-web01`, `web-web02`)
with 3 copies each, 6 labs in all. There is no group router (`"subrouter": false`): the border
routes the `web` subnet itself.

All commands run from `Deploy/`. The common steps (Terraform, VPN profiles, `vyos`, admin VPN) are
detailed in [Deployment.md](../../Deployment.md); only the iTicket specific part is described here.

```bash
export SCENARIO=iticket
```

## 1. Infrastructure

Check the workspace first: it selects the ESXi host. The WAN of the border (`iticket-border`)
is `border_wan` of the workspace in `terraform/providers/esxi/variables.auto.tfvars`, or a DHCP
lease without it (see [Border WAN on DHCP](../../Deployment.md#border-wan-on-dhcp)): two borders on
the same LAN need two addresses.

On an ESXi without SSH, the VMs are created by hand from generated vmx instead of this `apply`:
follow [ManualDeployment.md](../../ManualDeployment.md), then continue at step 2.

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi workspace show
```

```bash
sops --output-type json -d secrets.enc.yaml > /tmp/vars.json && terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi apply -parallelism=4 -var-file=/tmp/vars.json; rm -f /tmp/vars.json
```

## 2. Network and admin VPN

```bash
terraform -chdir=scenarios/$SCENARIO/terraform/providers/esxi output -json lab | uv run --project ../cyberlab cyberlab lab-vpn --output-dir ../Wireguard/$SCENARIO
```

With a DHCP WAN, add `--endpoint <border address>`, and give that address to Ansible in
`ansible/inventory/host_vars/iticket-border.yml` (`ansible_host`, `vyos_wan_subnet`).

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/common/ansible/playbooks/lab_network.yaml
```

```bash
sudo install -m 600 ../Wireguard/$SCENARIO/$TF_WORKSPACE/peers/admin/admin01.conf /etc/wireguard/lab-admin.conf
```

```bash
sudo wg-quick up lab-admin
```

## 3. iTicket application

Deploys the app on every host of the `web-iticket` group: extracts `iticket.tar.gz` and
`git_leaked.tar.gz`, renders `.env` from the secrets in `inventory/group_vars/web-iticket.yml`,
renders one `docker/labs/lab<N>.env` per copy, then runs `docker compose up` for each copy.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/deploy-web-app.yml
```

After a change of the secrets, the MySQL volumes still hold the old passwords and the `database`
container stays unhealthy. Tear the copies down with their volumes during the same run:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/deploy-web-app.yml -e iticket_reset_db=true
```

## Access to the labs

nginx routes by host name: an address without one (`https://10.129.17.10:8043/`) gets no answer.
Through the VPN, each student points the three names at the host of their lab, in `/etc/hosts`
(`C:\Windows\System32\drivers\etc\hosts` on Windows):

```
10.129.17.10  iticket.local manage.iticket.local monitoring.iticket.local
```

| Lab | Host | Port (HTTPS) |
|---|---|---|
| 1, 2, 3 | `web-web01` (`10.129.17.10`) | 8043, 8143, 8243 |
| 4, 5, 6 | `web-web02` (`10.129.17.11`) | 8043, 8143, 8243 |

The leaked `.git` is on `https://manage.iticket.local:<port>/.git/`.

## Settings

| Variable | Where | Meaning |
|---|---|---|
| `count` of `web` | `lab.json` | hosts of the `web` subnet |
| `students` of `web` | `groups.json` | VPN profiles of the students |
| `webapp_number` | `inventory/group_vars/web-iticket.yml` | copies of the stack per host |
| `iticket_*` secrets | `inventory/group_vars/web-iticket.yml` | values of the rendered `.env`; the leaked `.env` in `git_leaked.tar.gz` holds the same ones, except `MONITORING_SECRET_KEY`. Changing one means rebuilding that archive |
| `http_port`, `https_port`, `lab_db_port` | `playbooks/roles/iticket/defaults/main.yml` | ports of `lab1` (8080, 8043, 3311); `env.j2` adds 100 per copy (`lab2`: 8180, 8143, 3411) |
| `iticket_reset_db` | `playbooks/roles/iticket/defaults/main.yml` | `true` drops the volumes before `up` |
