from ansible.errors import AnsibleParserError
from ansible.plugins.inventory import BaseInventoryPlugin
import glob
import subprocess
import os
import ipaddress

try:
    from ansible.template import trust_as_template
except ImportError:  # ansible-core < 2.19 templates every inventory string
    def trust_as_template(value):
        return value

# Fallback for Terraform outputs older than facts.firewall.nat_sources
NAT_SOURCES = ["10.0.0.0/8"]

DOCUMENTATION = r"""
    name: lab
    short_description: Builds the lab inventory from the Terraform outputs
    description:
      - Runs C(terraform output -json) in the Terraform root of the scenario and reads the C(lab) output.
      - Each VM is added to C(group_<group>), to C(<os>_hosts) and to the Ansible groups mapped to its role in O(role_file).
      - The border and the group routers are also added to C(vyos), C(lab_border) / C(lab_routers), with their VyOS variables.
      - Without C(lab.subrouter) there is no router: the border holds C(.1) of the subnet of every group and serves their DHCP.
      - The inventory source file must be named C(tf_inventory.yaml) or C(tf_inventory.yml).
    options:
      plugin:
        description: Name of the plugin, must be C(lab).
        required: true
        choices: ['lab']
      provider:
        description:
          - Provider directory under C(<scenario>/terraform/providers) holding the root to read.
          - Set it in the inventory file or with the LAB_PROVIDER environment variable; the file wins over the variable.
        type: str
        default: esxi
        choices: ['esxi', 'proxmox']
        env:
          - name: LAB_PROVIDER
      role_file:
        description:
          - Path to a YAML or JSON file mapping each lab role (the C(role) field of a Terraform VM) to a list of Ansible groups.
          - A relative path is resolved from the directory of the inventory source file, not from the current directory.
          - "Example: C({\"airocorp_sql\": [\"mssql_servers\", \"airocorp_domain_members\"]})."
        type: str
        required: true
"""

EXAMPLES = r"""
# scenarios/airocorp/ansible/inventory/tf_inventory.yaml
plugin: lab
provider: esxi
role_file: ../lab_roles.json   # -> scenarios/airocorp/lab_roles.json
"""


class InventoryModule(BaseInventoryPlugin):

    NAME = 'lab'

    def verify_file(self, path):
        """Accept only inventory sources named tf_inventory.yaml / tf_inventory.yml."""
        valid = False
        if super(InventoryModule, self).verify_file(path):
            if path.endswith(('tf_inventory.yaml', 'tf_inventory.yml')):
                valid = True
        return valid

    def parse(self, inventory, loader, path, cache=True):
        super().parse(inventory, loader, path, cache)
        # load tf_inventory.yaml and validate it against the options declared in DOCUMENTATION
        self._read_config_data(path)

        # path = <scenario>/ansible/inventory/tf_inventory.yaml -> <scenario>/
        config_dir = os.path.dirname(os.path.abspath(path))
        scenario_dir = os.path.normpath(os.path.join(config_dir, '..', '..'))

        provider_name = self.get_option('provider')
        role_file = self.get_option("role_file")

        # The roots of a scenario live in <scenario>/terraform/providers/<provider>. On ESXi a
        # single root holds the networks and the VMs; on Proxmox the VMs have their own root
        provider_dir = os.path.join(scenario_dir, 'terraform', 'providers', provider_name)
        if glob.glob(os.path.join(provider_dir, '*.tf')):
            tf_dir = provider_dir
        else:
            matches = glob.glob(os.path.join(provider_dir, '*-vms'))
            if len(matches) != 1:
                raise AnsibleParserError(
                    f"Expected a Terraform root or exactly one *-vms directory in {provider_dir}, found: {matches}"
                )
            tf_dir = matches[0]
        
        result = subprocess.run(
            ['terraform', 'output', '-json'],
            cwd=tf_dir,
            capture_output=True,
            text=True,
            check=True
        )
        outputs = loader.load(result.stdout)

        # Ansible downgrades any exception here to a warning and silently drops every host, so what
        # the root gives back is checked by hand rather than failing on a KeyError nobody can read
        if "lab" not in outputs:
            raise AnsibleParserError(
                f"No `lab` output in {tf_dir}: that root has not been applied, or its selected "
                f"workspace ({os.environ.get('TF_WORKSPACE') or 'the one of .terraform/environment'}) "
                "holds no state. On the other hypervisor, set LAB_PROVIDER."
            )

        facts = outputs["lab"]["value"]

        missing = [
            key for key, present in {
                "instance": "instance" in facts,
                "vpn.enabled": "enabled" in (facts.get("vpn") or {}),
                "border.wan_allowed_sources": "wan_allowed_sources" in facts.get("border", {}),
            }.items() if not present
        ]
        if missing:
            raise AnsibleParserError(
                f"The Terraform state of {tf_dir} predates this plugin, missing: {', '.join(missing)}. "
                "Run terraform apply in that root."
            )

        roles = loader.load_from_file(os.path.join(config_dir, os.path.expanduser(role_file)))

        # Read from the state itself, not from the environment: a role that needs a file per lab
        # instance cannot then pick one that does not match what is deployed. The scenario comes
        # from the path of this inventory, the only thing that says which lab is being parsed
        self.inventory.set_variable("all", "lab_instance", facts["instance"])
        self.inventory.set_variable("all", "lab_scenario", os.path.basename(scenario_dir))

        for vm in facts["vms"].values():
            hostname = vm["name"]
            self.inventory.add_host(hostname)
            # The hostname of the vm in the lab
            # The inventory name stays <group>-<machine>, unique on the hypervisor
            self.inventory.set_variable(hostname, "lab_hostname", vm.get("hostname") or vm["name"])
            # first NIC: transit for the routers, WAN for the border
            # null with a pure DHCP lease: the address is only known at boot
            if vm["nics"][0]["address"]:
                self.inventory.set_variable(hostname, "ansible_host", self.ip(vm["nics"][0]["address"]))
            elif vm["kind"] == "border":
                self.display.vvv(f"{hostname}: WAN on DHCP, ansible_host comes from inventory/host_vars/{hostname}.yml")
            else:
                self.display.warning(f"{hostname}: pure DHCP lease on its first NIC, no ansible_host")
            if vm["group"]:
                self.add_to_group(hostname, f"group_{vm['group']}") # group_<group_name> (ex: group_a380)

            if vm["kind"] == "border":
                for key, value in self.border_vars(facts).items():
                    self.inventory.set_variable(hostname, key, value)
                self.add_to_group(hostname, "vyos")
                self.add_to_group(hostname, "lab_border")
            elif vm["kind"] == "router":
                for key, value in self.router_vars(vm, facts).items():
                    self.inventory.set_variable(hostname, key, value)
                self.add_to_group(hostname, "vyos")
                self.add_to_group(hostname, "lab_routers")
            else:
                self.add_machine(vm, roles)

        # the routers are only reachable through the border. Without lab.subrouter there is none
        if "border" in facts["vms"] and any(vm["kind"] == "router" for vm in facts["vms"].values()):
            # templated at connection time: also follows an ansible_host set in host_vars (DHCP WAN)
            border_name = facts["vms"]["border"]["name"]
            proxy_command = (
                "ssh -W %h:%p -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
                "vyos@{{ hostvars['" + border_name + "'].ansible_host }}"
            )
            self.inventory.add_group("lab_routers")
            self.inventory.set_variable("lab_routers", "ansible_paramiko_proxy_command", trust_as_template(proxy_command))

    @staticmethod
    def ip(address):
        """'10.10.30.10/24' -> '10.10.30.10'"""
        return str(ipaddress.ip_interface(address).ip)

    def add_to_group(self, hostname, group):
        """add_host() fails if the group does not exist yet."""
        self.inventory.add_group(group)
        self.inventory.add_host(hostname, group)

    def add_machine(self, vm, roles):
        hostname = vm["name"]
        if vm["role"] not in roles:
            raise AnsibleParserError(f"Role '{vm['role']}' of {hostname} is missing from the role file")
        for group in roles[vm["role"]]:
            self.add_to_group(hostname, group)
        self.add_to_group(hostname, f"{vm['os']}_hosts")

        self.inventory.set_variable(hostname, "ansible_user", vm["admin_user"])
        self.inventory.set_variable(hostname, "ansible_password", vm["admin_password"])

    def border_vars(self, facts):
        """vyos_base variables of the border: one trunk VIF per group, and one route per router.

        With lab.subrouter, each group is reached through its transit VIF. Without it there is no
        router: the border holds .1 of the subnet of every group on the trunk and serves their DHCP.
        """
        networks = sorted(facts["networks"].values(), key=lambda net: net["vlan"])
        # Terraform says which networks the border carries: the transit of each group, or every
        # subnet when there is no group router
        vifs = [net for net in networks if f"{net['group']}/{net['subnet']}" in facts["border"]["trunk"]]
        transits = [net for net in vifs if net["subnet"] == "transit"]

        # Insertion order follows the VLAN sort above, so the generated configuration is stable
        vifs_by_group = {}
        for vif in vifs:
            vifs_by_group.setdefault(vif["group"], []).append(vif)

        border_nics = facts["vms"]["border"]["nics"]
        wan_address = border_nics[0]["address"]
        return {
            "vyos_interfaces_l3": {
                "eth0": {
                    "name": "wan",
                    "address": wan_address if wan_address is not None else "dhcp",
                    "mac": border_nics[0].get("mac"),
                },
                "eth1": {
                    "name": "trunk",
                    "mac": border_nics[1].get("mac"),
                    "vifs": [self.border_vif(net, facts) for net in vifs],
                },
            },
            # the subnets the border routes itself are directly connected: nothing to route
            # next hop: the address the router of the group holds on its transit (its first NIC)
            "vyos_static_routes": [
                {"prefix": net["group_range"], "next_hop": self.ip(facts["vms"][f"{net['group']}/router"]["nics"][0]["address"])}
                for net in transits
            ],
            "vyos_nat_sources": facts["firewall"].get("nat_sources", NAT_SOURCES),
            # One field decides everywhere: the templates never test a null, a length or a type
            "lab_vpn_enabled": facts["vpn"]["enabled"],
            "vyos_firewall_vpn_admin_subnet": facts["vpn"]["admin_subnet"],
            "vyos_vpn_groups": facts["vpn"]["groups"],
            "vyos_wan_allowed_sources": facts["border"]["wan_allowed_sources"],
            # null with a DHCP WAN: set it in host_vars to keep the lab off the host network
            "vyos_wan_subnet": facts["border"]["wan_subnet"],
            # One zone per group, carrying its transit VIF or every subnet VIF the border routes
            # itself. Inside a zone VyOS lets the traffic through, so the subnets of a flat group
            # all see each other: the rules of students_can_reach and allowed_flows need a group
            # router, which is the only place that applies them
            "vyos_firewall_zones": [
                {
                    "name": group,
                    "interfaces": [f"eth1.{net['vlan']}" for net in group_vifs],
                    # a group that has a router already has its own filtering on it
                    "routed": bool(transits),
                }
                for group, group_vifs in vifs_by_group.items()
            ],
            # Without a router, the border holds the internet cut of the machines (LAB_INSTALLERS).
            # Otherwise each router holds the one of its own group
            "vyos_firewall_machines": [] if transits else sorted(
                self.ip(nic["address"])
                for vm in facts["vms"].values()
                if vm["kind"] == "machine"
                for nic in vm["nics"]
                if nic["address"]
            ),
        }

    def border_vif(self, net, facts):
        """One trunk VIF of the border: the transit of a group, or a subnet the border routes itself."""
        vif = {
            "name": net["group"] if net["subnet"] == "transit" else f"{net['group']}-{net['subnet']}",
            "vlan_id": net["vlan"],
            # the address the border declares on this VLAN (with its prefix: the VIF takes a CIDR)
            "address": facts["border"]["trunk"][f"{net['group']}/{net['subnet']}"],
            "subnet": net["cidr"],
        }
        # the border is the gateway of this subnet, so it serves its DHCP
        if net["subnet"] != "transit" and net["dhcp"]:
            vif["dns"] = facts["dns"][0]
            vif["dhcp"] = self.dhcp_service(net, facts, subnet_id=net["vlan"])
        return vif

    def dhcp_service(self, net, facts, subnet_id=None):
        """DHCP of a subnet: its range, and a reservation for every NIC that has a fixed host."""
        first_address = ipaddress.ip_network(net["cidr"]).network_address
        return {
            "subnet_id": net["subnet_id"] if subnet_id is None else subnet_id,
            "range_id": 0,
            "dhcp_start": str(first_address + net["dhcp"]["start"]),
            "dhcp_stop": str(first_address + net["dhcp"]["stop"]),
            # NICs on DHCP with a host: the server always hands them out this address
            "static_mappings": [
                {"name": f"{vm['name']}-nic{index}", "mac": nic["mac"], "ip": self.ip(nic["address"])}
                for vm in facts["vms"].values()
                for index, nic in enumerate(vm["nics"])
                if nic["network"] == f"{net['group']}/{net['subnet']}" and nic.get("dhcp") and nic["address"]
            ],
        }

    def router_vars(self, vm, facts):
        """vyos_base variables of a group router. The NIC order gives the interface name."""
        interfaces = {}
        firewall_subnets = []
        # flows are {from:<subnet_name>, to:<subnet_name>} and allow all.
        # copy: the management flows added below are specific to this router
        flows = [dict(flow) for flow in facts["router"]["allowed_flows"]]

        for index, nic in enumerate(vm["nics"]):
            net = facts["networks"][nic["network"]]
            if net["subnet"] != "transit":
                firewall_subnets.append({"name": net["subnet"], "interface": f"eth{index}"}) # Subnets that are subject to firewall rules
            interface = {
                "name": net["subnet"],
                "address": nic["address"],
                "subnet": net["cidr"],
                # fixed by Terraform
                "mac": nic.get("mac"),
            }
            if net["dhcp"]:
                interface["dns"] = facts["dns"][0]
                interface["dhcp"] = self.dhcp_service(net, facts)
            # A management subnet wont be subject to firewall rules we create the flows for it
            if net.get("management") is True:
                for nic2 in vm["nics"]:
                    if nic2["network"] != nic["network"] and "transit" not in nic2["network"]: # allow management subnets to access all other subnets except transit
                        net2 = facts["networks"][nic2["network"]]
                        flow = {"from": net["subnet"], "to": net2["subnet"]}
                        if flow not in flows: # Unique elements
                            flows.append(flow)
            interfaces[f"eth{index}"] = interface
        return {
            "vyos_interfaces_l3": interfaces,
            "vyos_firewall_subnets": firewall_subnets,
            "vyos_firewall_students_can_reach": facts["router"]["students_can_reach"],
            "vyos_firewall_allowed_flows": flows,
            "lab_vpn_enabled": facts["vpn"]["enabled"],
            "vyos_firewall_vpn_subnet": facts["vpn"]["groups"].get(vm["group"], {}).get("subnet"),
            "vyos_firewall_vpn_admin_subnet": facts["vpn"]["admin_subnet"],
            # Without a VPN these are the only sources that reach the subnets from the transit
            "vyos_wan_allowed_sources": facts["border"]["wan_allowed_sources"],
            # Known addresses only: a pure DHCP lease is not in LAB_INSTALLERS (no internet while deploying)
            "vyos_firewall_machines": sorted(
                str(ipaddress.ip_interface(nic["address"]).ip)
                for other in facts["vms"].values()
                if other["kind"] == "machine" and other["group"] == vm["group"]
                for nic in other["nics"]
                if nic["address"]
            ),
        }
