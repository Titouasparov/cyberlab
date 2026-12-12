import argparse
from cyberlab.modules import flags, lab_vpn, wg, snapshots, deploy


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

  parser_flags = subparsers.add_parser(
      "flags", help="One flag per host and per privilege level, different in every group"
  )
  flags.setup_parser(parser_flags)

  parser_snapshots = subparsers.add_parser(
        "snapshots", help="Manage snapshots"
    )
  snapshots.setup_parser(parser_snapshots)

  parser_deploy = subparsers.add_parser(
      "deploy", help="Deploy a scenario: Terraform, VPN, network, flags and playbooks"
  )
  deploy.setup_parser(parser_deploy)

  args = parser.parse_args()

  if args.command == "wg":
    wg.run(args)
  elif args.command == "lab-vpn":
    lab_vpn.run(args)
  elif args.command == "flags":
    flags.run(args)
  elif args.command == "snapshots":
    snapshots.run(args)
  elif args.command == "deploy":
    deploy.run(args)


if __name__ == "__main__":
  main()
