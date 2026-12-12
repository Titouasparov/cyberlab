import json
from pathlib import Path
import re
import shutil
import sys

from cyberlab.modules.wg import generate_wireguard_keypair, get_public_key_from_private

ADMIN_DIR = "admin"


def setup_parser(parser):
    """Configures the arguments of the per-group VPN generator."""
    parser.add_argument(
        "--facts",
        dest="facts",
        default="-",
        help="Output of `terraform output -json lab` (default: stdin)",
    )
    parser.add_argument(
        "--endpoint",
        dest="endpoint",
        required=False,
        help="Public IP or domain of the border VyOS (default: its WAN address from the facts)",
    )
    parser.add_argument(
        "--port",
        dest="port",
        type=int,
        default=51820,
        help="Server listening port (default: 51820)",
    )
    parser.add_argument(
        "--peer-port",
        dest="peer_port",
        type=int,
        default=None,
        help="Port written in the profiles if forwarded (defaults to --port)",
    )
    parser.add_argument(
        "--interface",
        dest="interface",
        default="wg0",
        help="WireGuard interface name (default: wg0)",
    )
    parser.add_argument(
        "--output-dir",
        dest="output_dir",
        required=True,
        help="Base output directory, private keys included",
    )


def write_private(path, content):
    """Writes a file readable by its owner only."""
    path.touch(mode=0o600, exist_ok=True)
    path.chmod(0o600)
    path.write_text(content)


def read_private_key(path):
    """Reuses the key of an existing profile: a keypair does not depend on the addresses."""
    if not path.exists():
        return None
    match = re.search(r"(?m)^PrivateKey = (.+)$", path.read_text())
    return match.group(1).strip() if match else None


def run(args, facts=None):
    """Generates one profile per student. Existing keys are kept, removed students are revoked."""
    # facts: already parsed by a caller such as `cyberlab deploy`, read from --facts otherwise
    if facts is None:
        raw_facts = sys.stdin.read() if args.facts == "-" else Path(args.facts).read_text()
        facts = json.loads(raw_facts)
    vpn = facts.get("vpn")

    if not args.endpoint:
        # Defaults to the first address of the border, its WAN
        border_nics = (facts.get("vms") or {}).get("border", {}).get("nics", [])
        addresses = [nic["address"] for nic in border_nics if nic.get("address")]
        if not addresses:
            print("Error: no address found for the border, pass --endpoint", file=sys.stderr)
            sys.exit(1)
        args.endpoint = addresses[0].split("/")[0]

    if vpn is None or "admin_addresses" not in vpn:
        print("Error: the facts are outdated, run terraform apply first", file=sys.stderr)
        sys.exit(1)
    groups = vpn["groups"]
    # One directory per lab instance: two hypervisors run two labs that share the scenario, so a
    # flat layout would overwrite the server keys and the profiles of the other one. Refusing facts
    # without the instance keeps that from happening silently
    if not (facts.get("vpn") or {}).get("enabled"):
        print("Error: this lab has no VPN (border.vpn.enabled = false)", file=sys.stderr)
        sys.exit(1)

    instance = facts.get("instance")
    if not instance:
        print("Error: no lab instance in the facts, run terraform apply first", file=sys.stderr)
        sys.exit(1)

    base_dir = Path(args.output_dir) / instance
    server_dir = base_dir / "server"
    peers_dir = base_dir / "peers"
    server_dir.mkdir(parents=True, exist_ok=True)
    peers_dir.mkdir(parents=True, exist_ok=True)

    

    vars_path = server_dir / "vars.json"
    server_priv = None
    if vars_path.exists():
        interfaces = json.loads(vars_path.read_text()).get("wireguard_wg_interfaces", [])
        for iface in interfaces:
            if iface.get("interface") == args.interface:
                server_priv = iface.get("private_key")

    if server_priv:
        server_pub = get_public_key_from_private(server_priv)
    else:
        server_priv, server_pub = generate_wireguard_keypair()

    endpoint_port = args.peer_port if args.peer_port is not None else args.port
    peers = []
    created = 0

    profiles = [
        (ADMIN_DIR, f"admin{admin:02d}", f"Lab administrator {admin:02d}", address, vpn["admin_allowed_ips"])
        for admin, address in enumerate(vpn["admin_addresses"], start=1)
    ]
    for group_name, group in sorted(groups.items()):
        for student, address in enumerate(group["addresses"], start=1):
            profiles.append(
                (
                    group_name,
                    f"{group_name}-student{student:02d}",
                    f"{group_name} student {student:02d}",
                    address,
                    group["allowed_ips"],
                )
            )

    for directory, peer_id, description, address, allowed_ips in profiles:
        group_dir = peers_dir / directory
        group_dir.mkdir(exist_ok=True)
        conf_path = group_dir / f"{peer_id}.conf"

        # The profile is always rewritten so that every address follows the facts. The keypair is
        # kept when it is still there: a renumbering never forces a student to reimport
        client_priv = read_private_key(conf_path)
        if client_priv:
            client_pub = get_public_key_from_private(client_priv)
        else:
            client_priv, client_pub = generate_wireguard_keypair()
            created += 1

        peers.append(
            {
                "id": peer_id,
                "description": description,
                "pubkey": client_pub,
                "allowed_ip": address,
            }
        )
        write_private(
            conf_path,
            f"""[Interface]
PrivateKey = {client_priv}
Address = {address}

[Peer]
PublicKey = {server_pub}
Endpoint = {args.endpoint}:{endpoint_port}
AllowedIPs = {allowed_ips}
PersistentKeepalive = 25
""",
        )

    # Removes the profiles of the students and groups that are gone
    kept = {f"{peer['id']}.conf" for peer in peers}
    for group_dir in peers_dir.iterdir():
        if group_dir.name not in groups and group_dir.name != ADMIN_DIR:
            shutil.rmtree(group_dir)
            continue
        for conf_path in group_dir.iterdir():
            if conf_path.name not in kept:
                conf_path.unlink()

    server_vars = {
        "wireguard_wg_interfaces": [
            {
                "interface": args.interface,
                "private_key": server_priv,
                "address": vpn["server_address"],
                "port": args.port,
                "description": f"Lab VPN - {args.interface}",
                "peer": peers,
            }
        ]
    }
    write_private(vars_path, json.dumps(server_vars, indent=2))

    print(f"[+] {len(peers)} profile(s), {created} new. Server vars: {vars_path}")
