# Scenarios

A scenario is everything specific to one lab. The rest of `Deploy/` is the engine, shared by all the labs: Packer templates, Terraform stacks and modules, VyOS roles.

**Rule:** what serves at least two scenarios goes to the engine, the rest stays here. The engine never names a scenario, a subnet or an application.

```text
scenarios/<name>/
├── lab.json            # subnets, machines, firewall flows
├── groups.json         # student groups
├── lab_roles.json      # role of a machine => its Ansible groups
├── playbooks/
│   └── roles/          # roles of the scenario
├── files/              # files used by the playbooks
└── inventory/
    ├── group_vars/     # *.yml written by hand, *.json generated
    ├── host_vars/      # generated
    ├── groups.yaml     # parent groups (children), written by hand
    └── hosts.json      # generated
```

To add a scenario, create this folder, then follow [Deployment.md](../Deployment.md) with `SCENARIO=<name>`.

The Terraform stacks keep one state each, so one scenario can run at a time: deploying another one replaces the current one. IP ranges, VLANs and VM ids only depend on the group ids.
