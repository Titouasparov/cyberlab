import ipaddress
import json
from pathlib import Path
import shutil
import subprocess
import sys


def generate_wireguard_keypair():
    """Generates a WireGuard private/public keypair using the wg tool."""
    priv = subprocess.check_output(["wg", "genkey"]).decode("utf-8").strip()
    pub = (
        subprocess.check_output(["wg", "pubkey"], input=priv.encode("utf-8"))
        .decode("utf-8")
        .strip()
    )
    return priv, pub


def get_public_key_from_private(priv_key):
    """Derives the public key from a given WireGuard private key."""
    return (
        subprocess.check_output(["wg", "pubkey"], input=priv_key.encode("utf-8"))
        .decode("utf-8")
        .strip()
    )


def setup_parser(parser):
    """Configures WireGuard-specific CLI arguments with server and peer prefixes."""
    # Paramètres du serveur
    parser.add_argument(
        "--server-interface",
        dest="interface",
        default="wg0",
        help="WireGuard interface name (default: wg0)",
    )
    parser.add_argument(
        "--server-address",
        dest="server_address",
        default=None,
        help="WireGuard server IP with CIDR mask (e.g., 10.40.0.1/22). Required on first run.",
    )
    parser.add_argument(
        "--server-port",
        dest="port",
        type=int,
        default=51820,
        help="Server listening port on the router (default: 51820)",
    )
    parser.add_argument(
        "--server-output-dir",
        dest="output_dir",
        default="./output",
        help="Base output directory for generated files",
    )

    # Paramètres des peers / sous-réseau
    parser.add_argument(
        "--peer-subnet",
        dest="subnet",
        required=True,
        help="Subnet specifically for these peers (e.g., 10.40.10.0/24)",
    )
    parser.add_argument(
        "--peer-port",
        dest="peer_port",
        type=int,
        default=None,
        help="Port written in peer config endpoint (defaults to --server-port if not set)",
    )
    parser.add_argument(
        "--peer-endpoint-ip",
        dest="peer_endpoint_ip",
        default="YOUR_EXTERNAL_IP_OR_PROXMOX",
        help="IP/Domain written in peer config endpoint",
    )
    parser.add_argument(
        "--peer-num-peers",
        dest="num_peers",
        type=int,
        required=True,
        help="Number of peer profiles to generate for this subnet",
    )
    parser.add_argument(
        "--peer-allowed-ips",
        dest="allowed_ips",
        default="0.0.0.0/0",
        help="AllowedIPs for the peer configuration section",
    )
    parser.add_argument(
        "--reset-peers",
        dest="reset_peers",
        action="store_true",
        help="Reset existing peers for this interface",
    )


def run(args):
    """Executes the generation of configurations, Ansible JSON, and local files."""
    # --- Directory Structure Setup ---
    base_dir = Path(args.output_dir)
    server_dir = base_dir / "server"
    server_dir.mkdir(parents=True, exist_ok=True)

    # --- Smart Load for existing vars.json ---
    json_file_path = server_dir / "vars.json"
    existing_data = {"wireguard_wg_interfaces": []}
    
    server_priv = None
    existing_peers = []
    existing_server_address = None
    
    if json_file_path.exists():
        try:
            existing_data = json.loads(json_file_path.read_text())
            for iface in existing_data.get("wireguard_wg_interfaces", []):
                if iface.get("interface") == args.interface:
                    server_priv = iface.get("private_key")
                    existing_server_address = iface.get("address")
                    if not args.reset_peers:
                        existing_peers = iface.get("peer", [])
                    else:
                        peer_dir = (base_dir / "peers")
                        if peer_dir.exists() and peer_dir.is_dir():
                            shutil.rmtree(peer_dir)
                    break
        except json.JSONDecodeError:
            pass

    # check server address (prioritize cli)
    server_address = args.server_address or existing_server_address

    if not server_address:
        print(
            "Error: --server-address is required for the first initialization of the interface.",
            file=sys.stderr,
        )
        sys.exit(1)

    if server_address.count("/") > 1:
        parts = server_address.split("/")
        server_address = f"{parts[0]}/{parts[1]}"

    # extract the IP address of the server to remove it from the client pool
    server_ip_str = server_address.split("/")[0]
    server_ip_obj = ipaddress.ip_address(server_ip_str)

    network = ipaddress.ip_network(args.subnet)
    usable_ips = list(network.hosts())
    client_ips = [ip for ip in usable_ips if ip != server_ip_obj]

    if args.num_peers > len(client_ips):
        print(
            f"Error: Not enough available IPs in subnet {args.subnet} for {args.num_peers} peers.",
            file=sys.stderr,
        )
        sys.exit(1)

    endpoint_port = args.peer_port if args.peer_port is not None else args.port

    subnet_folder_name = args.subnet.replace("/", "_")
    peers_dir = base_dir / "peers" / subnet_folder_name
    peers_dir.mkdir(parents=True, exist_ok=True)

    # Preserve or generate server key
    if not server_priv:
        server_priv, server_pub = generate_wireguard_keypair()
    else:
        server_pub = get_public_key_from_private(server_priv)

    start_index = len(existing_peers) + 1
    new_peers = []

    for i in range(args.num_peers):
        current_index = start_index + i
        peer_id = f"peer{current_index:02d}"
        client_priv, client_pub = generate_wireguard_keypair()
        client_ip = str(client_ips[i])

        peer_entry = {
            "id": peer_id,
            "description": f"Lab Profile - {peer_id} ({args.interface} {args.subnet})",
            "pubkey": client_pub,
            "allowed_ip": f"{client_ip}/32",
        }
        new_peers.append(peer_entry)

        peer_mask = args.subnet.split('/')[1] if '/' in args.subnet else '24'
        peer_conf = f"""[Interface]
PrivateKey = {client_priv}
Address = {client_ip}/{peer_mask}

[Peer]
PublicKey = {server_pub}
Endpoint = {args.peer_endpoint_ip}:{endpoint_port}
AllowedIPs = {args.allowed_ips}
PersistentKeepalive = 25
"""
        conf_file_path = peers_dir / f"{peer_id}.conf"
        conf_file_path.write_text(peer_conf)

    combined_peers = existing_peers + new_peers

    current_interface_config = {
        "interface": args.interface,
        "private_key": server_priv,
        "address": server_address,
        "port": args.port,
        "description": f"Lab VPN - {args.interface}",
        "peer": combined_peers,
    }

    if "wireguard_wg_interfaces" not in existing_data:
        existing_data["wireguard_wg_interfaces"] = []

    interfaces = existing_data["wireguard_wg_interfaces"]
    updated = False
    for idx, iface in enumerate(interfaces):
        if iface.get("interface") == args.interface:
            interfaces[idx] = current_interface_config
            updated = True
            break
    
    if not updated:
        interfaces.append(current_interface_config)

    json_content = json.dumps(existing_data, indent=2)
    json_file_path.write_text(json_content)

    print(json_content, file=sys.stdout)
    print(f"\n[+] Success! Added {args.num_peers} peer(s) for subnet {args.subnet}:", file=sys.stderr)
    print(f"    - Server JSON (Updated): {json_file_path}", file=sys.stderr)
    print(f"    - Total peers on interface {args.interface}: {len(combined_peers)}", file=sys.stderr)