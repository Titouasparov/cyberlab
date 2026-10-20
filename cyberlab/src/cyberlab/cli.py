import argparse
from cyberlab.modules import wg


def main():
  parser = argparse.ArgumentParser(
      description="Cyberlab automation tool"
  )
  subparsers = parser.add_subparsers(dest="command", required=True)

  parser_wg = subparsers.add_parser(
      "wg", help="Wireguard configuration generator"
  )
  wg.setup_parser(parser_wg)

  args = parser.parse_args()

  if args.command == "wg":
    wg.run(args)


if __name__ == "__main__":
  main()