# Structure

| File               | Purpose                            |
|--------------------|------------------------------------|
| `ansible.cfg`      | conf locale projet                 |
| `requirements.yml` | Collections + roles ansible galaxy |
| `requirements.txt` | python dep                         |

| Directory                 | Prupose                            |
|---------------------------|------------------------------------|
| `Inventory/`              | inventaire centralisé (qui gérer)  |
| `group_vars`, `hosts_var` | variables ansible groupe vs 1 host |
| `playbooks`               | quoi faire                         |

# Install

```bash
uvx tool install ansible
```

Install requirements:

```bash
uvx --from ansible-core ansible-galaxy collection install -r requirements.yml 
```

run:

```
uvx --with pywinrm --from ansible-core ansible-playbook -i inventory/hosts.yml playbooks/domain_controller.yml
```