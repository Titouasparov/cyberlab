# Exam sessions of airocorp

The same lab, deployed twice with different secrets and a few different vulnerabilities, so students
of the first session cannot hand the answers to those of the resit. The attack **path** keeps the
same shape and difficulty; only what students copy between each other changes (names, passwords,
techniques).

A session is a var file passed to **every** playbook with `-e @sessions/<name>.yml`. The main session
has no file (the defaults). The resit is `sessions/resit.yml`.

## Deploy the main session

Nothing special: deploy as usual (no `-e @sessions/...`), then the flags.

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/airocorp/ansible/inventory scenarios/airocorp/ansible/playbooks/site.yaml
```

## Deploy the resit session

Start from **fresh VMs** (recreate the clones): the playbooks add things, they do not remove the
ones of the main session, so the old users, shares and keys would stay. Then, on the border and the
router first (`lab_network.yaml`), and on `site.yaml`, pass the session file:

```bash
ANSIBLE_CONFIG=scenarios/common/ansible/ansible.cfg ansible-playbook -i scenarios/common/ansible/inventory -i scenarios/airocorp/ansible/inventory scenarios/airocorp/ansible/playbooks/site.yaml -e @scenarios/airocorp/ansible/sessions/resit.yml
```

New flags for the resit (the answer key is `flags_<instance>.json`, mode 600, never committed):

```bash
terraform -chdir=scenarios/airocorp/terraform/providers/esxi output -json lab | cyberlab flags --output-dir scenarios/airocorp/ansible --rotate
```

## What changes between the two sessions

| Step | Main session | Resit (`resit.yml`) |
|---|---|---|
| Web app on the DMZ | `airocorp` (Laravel) | `showcase` (plain PHP site), **path traversal** on the careers upload, two ways: an `authorized_keys` dropped in `~matthew/.ssh` opens SSH, or a `.phtml` written with `../` out of `uploads/` (where PHP is off) gives a web shell as `www-data` |
| DMZ user → `matthew` | writable backup cron (`www-data` → `matthew`) | the dropped SSH key gives `matthew` directly; from the web shell, `~matthew/.ssh` is writable by `www-data` |
| `matthew` → root | `sudo vim` (GTFOBins) | `sudo awk` (GTFOBins) |
| SQL creds | `app_airocorp` in the `.env` | `app_airocorp` in `config/database.php`, **other password** |
| Impersonation of `sa` | yes | yes (kept) |
| SQL password | `Air0cxrp!2026` | set in `resit.yml` |
| Into the workstation | `mfelix` is local admin, a WinRM/CredSSP session is open | **no `mfelix` admin, no WinRM/CredSSP**: `svc-rdsupport` is **Kerberoastable** (SPN `HTTP/support`) and a member of **Remote Desktop Users** |
| Privilege escalation on the workstation | none (already admin) | **Remote Mouse 3.007** (CVE-2021-35448): its GUI runs as SYSTEM in the RDP session, Settings → Image Transfer Folder → Change… → `cmd.exe` gives SYSTEM |
| KeePass of `omccormick` | in Documents | on the Desktop |
| `Administrator` and `svc-backup` passwords | the defaults | **rotated** (`domain_password`, `svc_backup_password`), so NTDS hashes dumped in the main session do not reopen them |
| Path to Domain Admin | GenericWrite → ForceChangePassword `svc-backup` → WriteDacl → DCSync | **identical** |
| Flags | seed 1 | seed 2 (`--rotate`) |

## Make another variant

`resit.yml` is the model. A new file (`sessions/make-up.yml`) can redefine any of:
`web_app` (`airocorp` or `showcase`), `web_root`, `db_password`, `web_privesc_user_method`
(`cron`, `sudo` or `none`), `web_backup_sudo_binary`, `web_privesc_user_sudo_binary`, `winrm_sessions`,
`local_admin_accounts`, `session_domain_users` (accounts with `spns`), `remote_desktop_users`,
`remote_mouse_enabled`, `workstation_users`, `keepass_database_dest`.

## Vigilance

- The Kerberoast password (`svc-rdsupport`) must be in the wordlist the students use (rockyou by
  default). Check it before the session.
- The Remote Mouse 3.007 installer is not committed (vulnerable app): drop it in
  `scenarios/common/ansible/ansible_collections/cyberlab/windows/roles/remote_mouse/files/RemoteMouse-3.007.exe`.
  Expected sha256 is in the role defaults.
- Deploy on fresh VMs, one session per instance; never mix the two on the same machines.
- `svc_backup_password` is applied `on_create`: it only changes on **fresh VMs** (the required
  flow). Re-running on an existing domain leaves svc-backup with its former password; `domain_password`
  (Administrator) is reset every run.
- The 100 domain users of `ad.json` keep the same passwords across sessions (they are off the attack
  path). Regenerate `ad.json` if you need every hash to differ too.
