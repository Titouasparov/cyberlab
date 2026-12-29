# jetparts

Active Directory practical: one Windows Server 2022 domain controller (`dc01`, domain
`jetparts.local`) per group. As shipped: 6 groups of 3 students (`jp1` to `jp6`), 13 VMs (border,
then a router and `dc01` per group), about 38 GB of RAM.

The vSwitch, the port groups, the lab range (`10.130.0.0/16`) and the border name differ from those of
airocorp and iticket: the labs can share one ESXi. `dc01` is `.10` of `<group>-intra`:

| Group | `dc01` | VLAN of `<group>-intra` |
|---|---|---|
| `jp1` | 10.130.18.10 | 102 |
| `jp2` | 10.130.34.10 | 202 |
| `jp3` | 10.130.50.10 | 302 |
| `jp4` | 10.130.66.10 | 402 |
| `jp5` | 10.130.82.10 | 502 |
| `jp6` | 10.130.98.10 | 602 |

## Attack path

| Step | Vulnerability | Where |
|---|---|---|
| 1 | Guest account enabled, share `Deploy` readable by Everyone | `smb_shares`, `playbooks/guest_share.yaml` |
| 2 | Password of `svc-deploy` in `setup-workstation.ps1` | `files/share/`, `svc_deploy_password` |
| 3 | `svc-deploy` has GenericWrite on `mreyes`: targeted Kerberoasting | `ad_acls` |
| 4 | Password of `mreyes` in rockyou | `ad.json` |
| 5 | `IT-Support` has AddSelf on `Server-Maintenance`, member of Remote Management Users: WinRM | `ad_acls`, `remote_management_groups` |
| 6 | Script run as SYSTEM every 2 minutes, writable by `Server-Maintenance` | `playbooks/maintenance_task.yaml` |
| 7 | NTDS dump | |

The variables are in `ansible/inventory/group_vars/jetparts_domain.yaml`.

## Deployment

Same steps as the other labs, see [Deployment.md](../../Deployment.md), from `Deploy/`:

```bash
export SCENARIO=jetparts LAB_PROVIDER=esxi TF_WORKSPACE=esxi1
```

```bash
uv run --project ../cyberlab cyberlab deploy --scenario $SCENARIO --provider $LAB_PROVIDER --workspace $TF_WORKSPACE
```

Only the templates `tpl-vyos-router` and `tpl-win2022-server` are needed.

## Domain data

`ansible/ad.json` holds the 46 users, the OUs and the groups, in the format of `genAD` (`ADCode`).
Everybody has a random password except `mreyes`. If you change it, keep a password of rockyou.

## Between two sessions

The students change the domain (SPN of `mreyes`, members of `Server-Maintenance` and
`Administrators`) and `C:\Maintenance\cleanup.ps1`. The playbooks do not undo this: go back to the
`base` snapshot, or recreate the VMs.
