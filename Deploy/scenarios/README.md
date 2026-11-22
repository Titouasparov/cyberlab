# Scenarios

A scenario is everything specific to one lab. The rest of `Deploy/` is the engine, shared by all the labs: Packer templates, Terraform stacks and modules, VyOS roles.

**Rule:** what serves at least two scenarios goes to the engine, the rest stays here. The engine never names a scenario, a subnet or an application.

```text
scenarios/<name>/
├── lab.json            # subnets, machines, router firewall rules
├── groups.json         # student groups
├── ansible/
│   ├── lab_roles.json  # role of a machine => its Ansible groups
│   ├── playbooks/
│   │   └── roles/      # roles of the scenario
│   ├── files/          # files used by the playbooks
│   └── inventory/
│       ├── group_vars/ # written by hand
│       ├── groups.yaml # parent groups (children), written by hand
│       └── tf_inventory.yaml  # source of the inventory plugin, reads the Terraform facts
└── terraform/providers/
    ├── esxi/           # one state per hypervisor, one workspace per host
    └── proxmox/
        ├── 01-network/ # bridge, SDN zone and vnets
        └── 02-vms/     # the VMs of the lab
```

A Terraform root of a scenario holds only its provider and a call to the stack of the engine
(`common/Terraform/modules/esxi/lab`, `modules/proxmox/lab_network`, `modules/proxmox/lab`), which
reads `lab.json` and `groups.json` from the directory passed as `scenario_dir`. What belongs to the
scenario is its `variables.auto.tfvars`: datastore, template names or ids, WAN address of its border.

To add a scenario, create this folder, then follow [Deployment.md](../Deployment.md) with `SCENARIO=<name>`.

The Terraform stacks keep one state each, so one scenario can run at a time: deploying another one replaces the current one. IP ranges, VLANs and VM ids only depend on the group ids.
