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


def run(args):
    """Generates one profile per student. Existing keys are kept, removed students are revoked."""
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
    base_dir = Path(args.output_dir)
    server_dir = base_dir / "server"
    peers_dir = base_dir / "peers"
    server_dir.mkdir(parents=True, exist_ok=True)
    peers_dir.mkdir(parents=True, exist_ok=True)

    

    vars_path = server_dir / "vars.json"
    server_priv = None
    existing_peers = {}
    if vars_path.exists():
        interfaces = json.loads(vars_path.read_text()).get("wireguard_wg_interfaces", [])
        for iface in interfaces:
            if iface.get("interface") == args.interface:
                server_priv = iface.get("private_key")
                existing_peers = {peer["id"]: peer for peer in iface.get("peer", [])}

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
        existing = existing_peers.get(peer_id)

        # A profile can only be kept if its private key is still available
        if existing and existing["allowed_ip"] == address and conf_path.exists():
            peers.append(existing)
            # The border address can change between two deployments
            conf = conf_path.read_text()
            write_private(
                conf_path,
                re.sub(r"(?m)^Endpoint = .*$", f"Endpoint = {args.endpoint}:{endpoint_port}", conf),
            )
            continue
        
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
