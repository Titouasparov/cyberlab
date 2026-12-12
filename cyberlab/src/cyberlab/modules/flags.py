import hashlib
import json
from pathlib import Path
import sys
import time

# Non-privileged flag, then the one that requires administrator or root
LEVELS = ("user", "root")


def setup_parser(parser):
    """Configures the arguments of the flag generator."""
    parser.add_argument(
        "--facts",
        dest="facts",
        default="-",
        help="Output of `terraform output -json lab` (default: stdin)",
    )
    parser.add_argument(
        "--output-dir",
        dest="output_dir",
        required=True,
        help="Directory holding flags_<instance>.json: read by the flags role, and the answer key "
        "of the teacher. The name comes from the facts, so it always matches the lab deployed",
    )
    parser.add_argument(
        "--seed",
        dest="seed",
        default=None,
        help="Seed of the hash, kept in the output file (default: the current timestamp)",
    )
    parser.add_argument(
        "--rotate",
        dest="rotate",
        action="store_true",
        help="New seed and new flags everywhere, instead of keeping the ones already generated",
    )


def flag(seed, group, host, level):
    """md5(seed:group:host:level): one flag per group, per host and per privilege level.

    The seed is the timestamp of the first run, kept in the output file, so the flags of a lab
    never change behind the students: a host added later gets its own flag, the others keep theirs.
    """
    return hashlib.md5(f"{seed}:{group}:{host}:{level}".encode()).hexdigest()


def run(args, facts=None):
    """Writes one flag per host and per level. Existing flags are kept, removed hosts dropped."""
    # facts: already parsed by a caller such as `cyberlab deploy`, read from --facts otherwise
    if facts is None:
        raw_facts = sys.stdin.read() if args.facts == "-" else Path(args.facts).read_text()
        facts = json.loads(raw_facts)
    vms = facts.get("vms")
    instance = facts.get("instance")

    if not vms or not instance:
        print("Error: the facts are outdated, run terraform apply first", file=sys.stderr)
        sys.exit(1)

    output_dir = Path(args.output_dir)

    # argparse resolves --output to --output-dir by prefix, so an older command line would make a
    # directory out of the file name it passed, and the role would find nothing
    if output_dir.suffix == ".json":
        print(
            f"Error: --output-dir takes a directory, got {output_dir}: the file name comes from the facts",
            file=sys.stderr,
        )
        sys.exit(1)

    # The file is named after the lab the facts come from, which is also how the flags role finds
    # it: nothing has to repeat the instance, so no command can write to the wrong answer key.
    # Two deployments of a scenario share their hostnames, so nothing downstream would complain
    output = output_dir / f"flags_{instance}.json"

    previous = {}
    seed = args.seed

    if output.exists() and not args.rotate:
        stored = json.loads(output.read_text())
        previous = stored.get("hosts", {})
        seed = seed or stored.get("seed")

    seed = seed or str(time.time())

    hosts = {}
    created = 0
    for vm in sorted(vms.values(), key=lambda vm: vm["name"]):
        # The border and the routers belong to the lab, not to the exercise
        if vm["kind"] != "machine":
            continue
        name = vm["name"]
        if name in previous:
            hosts[name] = previous[name]
            continue
        created += 1
        hosts[name] = {
            "group": vm["group"],
            "os": vm["os"],
            "flags": {level: flag(seed, vm["group"], name, level) for level in LEVELS},
        }

    output.parent.mkdir(parents=True, exist_ok=True)
    # The answer key: not world-readable
    output.touch(mode=0o600, exist_ok=True)
    output.chmod(0o600)
    output.write_text(json.dumps({"seed": seed, "hosts": hosts}, indent=2, sort_keys=True) + "\n")

    dropped = sorted(set(previous) - set(hosts))
    summary = f"[+] {len(hosts)} host(s) written to {output}, {created} new"
    if dropped:
        summary += f", {len(dropped)} removed: {', '.join(dropped)}"
    print(summary)
