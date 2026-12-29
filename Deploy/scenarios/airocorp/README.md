# airocorp

Scenario-specific deployment detail for airocorp. The generic flow (prerequisites, network,
templates, VMs, VPN, flags answer key, snapshot) and the `cyberlab deploy` wrapper are in
[Deploy/Deployment.md](../../Deployment.md); read it first. Run every command from `Deploy/`, with
`SCENARIO=airocorp` exported as that guide shows.

The lab, its machines and the attack path are described in
[scenarios/README.md](../README.md). The sections below document the playbooks that
`scenarios/airocorp/ansible/playbooks/site.yaml` chains, in order, to populate the Windows domain,
the SQL Server and the web application.

Resit session: add `-e @scenarios/airocorp/ansible/sessions/resit.yml` to the `site.yaml` command
(or to `cyberlab deploy`), on fresh VMs. See `scenarios/airocorp/ansible/sessions/README.md`.

## dc

Creates the forest of each domain on its DC. The settings of a domain (`domain_name`, `domain_password`, gMSAs…) are in `inventory/group_vars/<domain>_domain.yaml`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/domain_controllers.yaml
```

## ad objects

Populates each domain with `ADCode` and `ad.json` (OUs, users, groups; one key per domain name), then creates the gMSAs and the computer accounts of the servers that use them. Can be run again. Before the join: the servers join already in the groups of their gMSA.

It also imports and links the GPOs of `scenarios/$SCENARIO/ansible/gpos` (`gpos` in `group_vars/<domain>_domain.yaml`; made in GPMC, saved with `Backup-GPO`, one `manifest.xml` for all), and creates the groups they add to local groups of the machines, in `OU=Permissions,OU=Groups`:

| Group | Members | GPO | Local group |
|---|---|---|---|
| `LA_<COMPUTER>` | `local_admin_accounts` of the host, for the hosts of `local_admin_hosts_groups` | `GRP_WKS_LocalAdmins` (Workstations OU) | Administrators |
| `RM_<COMPUTER>` | users of the `winrm_sessions` that target the host | `GRP_SRV_RemoteManagement` (Servers OU) | Remote Management Users |

The groups exist before the join, so the GPO finds them at the first boot. On a machine already joined, a membership change of the GPO itself applies at the next `gpupdate` or reboot.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/ad_objects.yaml
```

## join domain

Joins each Windows host of `domain_members` to its domain (`inventory/groups.yaml`).

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/domain_join.yaml
```

## workstation

Allows Remote Desktop for the domain users, and does the first logon of the accounts in `workstation_users` (`group_vars/workstations.yaml`) with a one-time autologon, so their first RDP session skips "Setting everything up for you". The workstation reboots once per account; a marker in `C:\ProgramData\Lab` keeps it from happening again. Also turns off sleep, hibernation and display timeout (policy keys): in a VM, sleep cuts the network for RDP and Ansible. The workstation must have joined the domain.

Then, for each entry of `winrm_sessions` (`target`, `user`, `password` in `group_vars/workstations.yaml`): allows the CredSSP delegation to the target, and creates a scheduled task `winrmConnection_<target>` (SYSTEM, at boot, started at once) that keeps a CredSSP session open to it as the user (role `winrm_connection`). The password of the user then sits in the LSASS of the target, and in clear text in `C:\ProgramData\Lab\winrmConnection_<target>.ps1` on the workstation. The target needs CredSSP on its WinRM service (`mssql` step) and the user in `RM_<TARGET>` (`ad objects` step); until then the task retries every 30 seconds.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/workstations.yaml
```

## management station (optional)

Installs the AD administration tools (RSAT: AD users and computers, AD PowerShell module, GPMC, DNS) on the hosts of the `management` role. They come from Windows Update: run it before closing the internet. The station must have joined the domain.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/management_stations.yaml
```

## mssql

Installs SQL Server 2022 (skipped if the service exists), then, from `group_vars/mssql_servers.yaml`:

- the impersonation chain, when `mssql_impersonate_login` is defined: this SQL login can impersonate the gMSA running the service, which can impersonate `sa`
- the databases of `mssql_databases` and the roles of their members. For the web application: `db_name`, with `db_user` in `db_datareader`, `db_datawriter` and `db_ddladmin`

Also disables Defender and enables CredSSP on the WinRM service, for the sessions of the workstations (see `workstation`).

Details: `scenarios/common/ansible/ansible_collections/cyberlab/windows/roles/mssql/README.md`. Run it before `dbeaver` and `webapp`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/mssql.yaml
```

## mssql backup

Creates a dummy service `AirocorpSqlBackup` on the SQL Servers (role `windows_service`: it starts and does nothing), and lets the gMSA `sql_svc$` control it (ACE added to the service SDDL). Needs the `ad objects` and `mssql` steps.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/mssql_backup.yaml
```

## dbeaver

Installs DBeaver on the workstations with a saved connection to the SQL Server of their lab, as the SQL login `mssql_impersonate_login` created by the `mssql` step (`group_vars/mssql_servers.yaml`, SQL authentication). The connection is written in the profile of `dbeaver_profile_user` (`group_vars/workstations.yaml`), created by the `workstation` step. Run it before closing the internet.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/dbeaver.yaml
```

## webapp

Deploys the Airocorp Laravel application behind Apache, in HTTPS. `db_engine` in the inventory chooses the database:

- `mariadb`: local MariaDB, created by this step
- `mssql`: the SQL Server of the lab, created by the `mssql` step, which must run first. This step installs the ODBC driver 18 and builds the `sqlsrv` / `pdo_sqlsrv` PHP extensions with PIE: it needs the internet

The `.env` is written from the inventory (`db_name`, `db_user`, `db_password`). Details: `scenarios/$SCENARIO/ansible/playbooks/roles/web_airocorp/README.md`.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/$SCENARIO/ansible/inventory scenarios/$SCENARIO/ansible/playbooks/webapp.yaml
```
