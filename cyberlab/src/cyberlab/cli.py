import argparse
from cyberlab.modules import inventory, lab_vpn, wg


def main():
  parser = argparse.ArgumentParser(
      description="Cyberlab automation tool"
  )
  subparsers = parser.add_subparsers(dest="command", required=True)

  parser_wg = subparsers.add_parser(
      "wg", help="Wireguard configuration generator"
  )
  wg.setup_parser(parser_wg)

  parser_lab_vpn = subparsers.add_parser(
      "lab-vpn", help="One WireGuard profile per student of each group"
  )
  lab_vpn.setup_parser(parser_lab_vpn)

  parser_inventory = subparsers.add_parser(
      "inventory", help="Ansible inventory from the Terraform facts"
  )
  inventory.setup_parser(parser_inventory)

  args = parser.parse_args()

  if args.command == "wg":
    wg.run(args)
  elif args.command == "lab-vpn":
    lab_vpn.run(args)
  elif args.command == "inventory":
    inventory.run(args)


if __name__ == "__main__":
  main()