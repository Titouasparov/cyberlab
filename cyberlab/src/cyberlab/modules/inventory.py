import ipaddress
import json
from pathlib import Path
import sys

from cyberlab.modules.lab_vpn import ADMIN_SUBNET, student_subnet

# Everything behind the border goes out through its WAN
NAT_SOURCES = ["10.0.0.0/8"]


def setup_parser(parser):
    """Configures the arguments of the Ansible inventory generator."""
    parser.add_argument(
        "--facts",
        dest="facts",
        default="-",
        help="Output of `terraform output -json lab` (default: stdin)",
    )
    parser.add_argument(
        "--roles-file",
        dest="roles_file",
        required=True,
        help="JSON file mapping each role of lab.json to its Ansible groups",
    )
    parser.add_argument(
        "--output",
        dest="output",
        required=True,
        help="Inventory to write. The generated variables go to group_vars and host_vars next to it",
    )


def border_vars(facts):
    """vyos_base variables of the border: one VIF on the trunk and one route per group."""
    transits = sorted(
        (net for net in facts["networks"].values() if net["subnet"] == "transit"),
        key=lambda net: net["vlan"],
    )
    wan_address = facts["vms"]["border"]["nics"][0]["address"]
    return {
        "vyos_interfaces_l3": {
            "eth0": {
                "name": "wan",
                "address": wan_address,
                "subnet": str(ipaddress.ip_interface(wan_address).network),
            },
            "eth1": {
                "name": "trunk",
                "vifs": [
                    {
                        "name": net["group"],
                        "vlan_id": net["vlan"],
                        "address": f"{net['border_ip']}/24",
                        "subnet": net["cidr"],
                    }
                    for net in transits
                ],
            },
        },
        "vyos_static_routes": [
            {"prefix": net["group_range"], "next_hop": net["router_ip"]}
            for net in transits
        ],
        "vyos_nat_sources": NAT_SOURCES,
        "vyos_firewall_vpn_admin_subnet": ADMIN_SUBNET,
        "vyos_firewall_groups": [
            {
                "name": net["group"],
                "interface": f"eth1.{net['vlan']}",
                "vpn_subnet": student_subnet(net["group_id"]),
            }
            for net in transits
        ],
    }


def router_vars(vm, facts):
    """vyos_base variables of a group router. The NIC order gives the interface name."""
    interfaces = {}
    firewall_subnets = []
    transit = facts["networks"][f"{vm['group']}/transit"]
    for index, nic in enumerate(vm["nics"]):
        net = facts["networks"][nic["network"]]
        if net["subnet"] != "transit":
            firewall_subnets.append({"name": net["subnet"], "interface": f"eth{index}"})
        interface = {
            "name": net["subnet"],
            "address": nic["address"],
            "subnet": net["cidr"],
        }
        if net["dhcp"]:
            first_address = ipaddress.ip_network(net["cidr"]).network_address
            interface["dns"] = facts["dns"][0]
            interface["dhcp"] = {
                "subnet_id": net["subnet_id"],
                "range_id": 0,
                "dhcp_start": str(first_address + net["dhcp"]["start"]),
                "dhcp_stop": str(first_address + net["dhcp"]["stop"]),
            }
        interfaces[f"eth{index}"] = interface
    return {
        "vyos_interfaces_l3": interfaces,
        "vyos_firewall_subnets": firewall_subnets,
        "vyos_firewall_vpn_subnet": student_subnet(transit["group_id"]),
        "vyos_firewall_vpn_admin_subnet": ADMIN_SUBNET,
        "vyos_firewall_machines": sorted(
            str(ipaddress.ip_interface(nic["address"]).ip)
            for other in facts["vms"].values()
            if other["kind"] == "machine" and other["group"] == vm["group"]
            for nic in other["nics"]
        ),
    }


def build_inventory(facts, roles):
    """Returns the inventory, group_vars and host_vars. Raises KeyError on a role missing from the roles file."""
    border_ip = str(ipaddress.ip_interface(facts["vms"]["border"]["nics"][0]["address"]).ip)
    hosts = {}
    host_vars = {}
    groups = {}

    def add_to_group(group, host):
        groups.setdefault(group, {"hosts": {}})["hosts"][host] = None

    for vm in facts["vms"].values():
        name = vm["name"]
        hosts[name] = {"ansible_host": str(ipaddress.ip_interface(vm["nics"][0]["address"]).ip)}

        if vm["group"]:
            add_to_group(f"group_{vm['group']}", name)

        if vm["kind"] == "border":
            host_vars[name] = border_vars(facts)
            add_to_group("vyos", name)
            add_to_group("lab_border", name)
        elif vm["kind"] == "router":
            host_vars[name] = router_vars(vm, facts)
            add_to_group("vyos", name)
            add_to_group("lab_routers", name)
        else:
            add_to_group(f"{vm['os']}_hosts", name)
            # Separate from <os>_hosts: Ansible loads only one file per group, and that one is in YAML
            add_to_group(f"lab_{vm['os']}", name)
            if vm["role"]:
                for group in roles[vm["role"]]:
                    add_to_group(group, name)

    # VyOS is configured before the admin VPN exists, so the routers are reached through the border.
    # Host keys are not checked because they change each time the lab is recreated
    proxy_command = (
        "ssh -W %h:%p -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "
        f"vyos@{border_ip}"
    )
    group_vars = {
        # libssh and paramiko both read this variable
        "lab_routers": {"ansible_paramiko_proxy_command": proxy_command},
        # What Terraform gave the machines, by Ansible group. They are reached through the admin VPN
        "lab_linux": {
            **facts["credentials"]["lab_linux"],
            "ansible_ssh_common_args": "-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null",
        },
        "lab_windows": facts["credentials"]["lab_windows"],
    }
    return {"all": {"hosts": hosts, "children": groups}}, group_vars, host_vars


def write_vars(directory, variables_by_name):
    """Replaces the generated files, so a removed VM leaves nothing behind. Those written by hand are in YAML."""
    directory.mkdir(exist_ok=True)
    for generated in directory.glob("*.json"):
        generated.unlink()
    for name, variables in variables_by_name.items():
        (directory / f"{name}.json").write_text(json.dumps(variables, indent=2) + "\n")


def run(args):
    """Writes the inventory from the Terraform facts."""
    raw_facts = sys.stdin.read() if args.facts == "-" else Path(args.facts).read_text()
    roles = json.loads(Path(args.roles_file).read_text())
    facts = json.loads(raw_facts)

    if "credentials" not in facts:
        print("Error: no credentials in the facts, run terraform apply first", file=sys.stderr)
        sys.exit(1)

    try:
        inventory, group_vars, host_vars = build_inventory(facts, roles)
    except KeyError as error:
        print(f"Error: role {error} is missing from {args.roles_file}", file=sys.stderr)
        sys.exit(1)

    output = Path(args.output)
    output.write_text(json.dumps(inventory, indent=2) + "\n")
    write_vars(output.parent / "group_vars", group_vars)
    write_vars(output.parent / "host_vars", host_vars)
    print(f"[+] {len(inventory['all']['hosts'])} host(s) written to {output}, {len(host_vars)} in host_vars")
