# iticket

A single `web` subnet holding `count` Ubuntu hosts (`web01`, `web02`, ...). Each host runs
`webapp_number` copies of the iTicket stack in Docker (`iticket_lab1`, `iticket_lab2`, ...), and
nginx serves an exposed `.git` (`docker/labgit`) whose history still holds the deleted `.env`.

All commands run from `Deploy/`. The common steps (Terraform, VPN profiles, `vyos`, admin VPN) are
detailed in [Deployment.md](../../Deployment.md); only the iTicket specific part is described here.

```bash
export SCENARIO=iticket
```

## 1. Infrastructure

Check the workspace first: it selects the ESXi host, and the border of this scenario
(`iticket-border`, WAN `192.168.1.51`) must not share it with another scenario on the same LAN.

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

## Settings

| Variable | Where | Meaning |
|---|---|---|
| `webapp_number` | `inventory/group_vars/web-iticket.yml` | copies of the stack per host |
| `iticket_*` secrets | `inventory/group_vars/web-iticket.yml` | values of the rendered `.env`; the leaked `.env` in `git_leaked.tar.gz` holds the same ones, except `MONITORING_SECRET_KEY`. Changing one means rebuilding that archive |
| `http_port`, `https_port`, `lab_db_port` | `playbooks/roles/iticket/defaults/main.yml` | ports of `lab1` (8080, 8043, 3311); `env.j2` adds 100 per copy (`lab2`: 8180, 8143, 3411) |
| `iticket_reset_db` | `playbooks/roles/iticket/defaults/main.yml` | `true` drops the volumes before `up` |
