"""`cyberlab deploy`: Terraform, VPN profiles, network, admin VPN, flags, then the playbooks."""

from pathlib import Path
import sys

from cyberlab.modules.deploy.pipeline import STEPS, Deployment, StepError
from cyberlab.modules.deploy.providers import PROVIDERS


def setup_parser(parser):
    parser.add_argument(
        "--scenario",
        required=True,
        help="Scenario to deploy: a directory of Deploy/scenarios holding ansible/playbooks/site.yaml",
    )
    parser.add_argument(
        "--provider",
        required=True,
        choices=sorted(PROVIDERS),
        help="Hypervisor to deploy on",
    )
    parser.add_argument(
        "--deploy-path",
        type=Path,
        default=None,
        help="Deploy/ directory of the repository (default: found from the current directory)",
    )
    parser.add_argument(
        "--secrets",
        type=Path,
        default=None,
        help="sops-encrypted secrets, created or completed when the provider's are missing "
        "(default: <deploy-path>/secrets.enc.yaml)",
    )
    parser.add_argument(
        "--key",
        type=Path,
        default=None,
        help="age key of sops (default: SOPS_AGE_KEY_FILE or the sops default)",
    )
    parser.add_argument(
        "--workspace",
        default=None,
        help="Terraform workspace, the ESXi host to act on (default: TF_WORKSPACE or the selected one)",
    )
    parser.add_argument(
        "--wireguard-dir",
        type=Path,
        default=None,
        help="Where the VPN profiles go (default: <deploy-path>/../Wireguard/<scenario>)",
    )
    steps = parser.add_mutually_exclusive_group()
    steps.add_argument("--from", dest="from_step", choices=STEPS, help="Resume at this step")
    steps.add_argument("--only", dest="only_step", choices=STEPS, help="Run this step alone")
    parser.add_argument(
        "-e",
        "--extra-vars",
        dest="extra_vars",
        action="append",
        default=[],
        help="Passed to the scenario playbook, e.g. -e iticket_reset_db=true (repeatable)",
    )
    parser.add_argument("--dry-run", action="store_true", help="Print the commands, change nothing")
    parser.add_argument("-y", "--yes", action="store_true", help="Do not ask before terraform apply")


def is_deploy_dir(path: Path) -> bool:
    return (path / "scenarios" / "common").is_dir()


def find_deploy_dir() -> Path | None:
    """Deploy/ of the repository: the current directory, one of its parents, or a Deploy/ next to them.

    Then the one next to this package, when it runs from the repository (uv run --project ...).
    """
    cwd = Path.cwd().resolve()
    for start in (cwd, Path(__file__).resolve()):
        for path in (start, *start.parents):
            for candidate in (path, path / "Deploy"):
                if is_deploy_dir(candidate):
                    return candidate
    return None


def available_scenarios(deploy_dir: Path):
    return sorted(p.parents[2].name for p in (deploy_dir / "scenarios").glob("*/ansible/playbooks/site.yaml"))


def selected_steps(args):
    if args.only_step:
        return [args.only_step]
    if args.from_step:
        return list(STEPS[STEPS.index(args.from_step):])
    return list(STEPS)


def fail(message):
    print(f"Error: {message}", file=sys.stderr)
    sys.exit(1)


def run(args):
    if args.deploy_path:
        deploy_dir = args.deploy_path.resolve()
        if not is_deploy_dir(deploy_dir):
            fail(f"{deploy_dir} is not the Deploy/ directory of the repository (no scenarios/common)")
    else:
        deploy_dir = find_deploy_dir()
        if deploy_dir is None:
            fail("Deploy/ not found from the current directory: run from the repository or pass --deploy-path")

    scenarios = available_scenarios(deploy_dir)
    if args.scenario not in scenarios:
        fail(f"unknown scenario {args.scenario}, one of: {', '.join(scenarios)}")

    provider = PROVIDERS[args.provider]
    scenario_dir = deploy_dir / "scenarios" / args.scenario
    if not provider.root(scenario_dir, "").is_dir():
        fail(f"{args.scenario} cannot be deployed on {args.provider}: no terraform/providers/{args.provider}")

    secrets = (args.secrets or deploy_dir / "secrets.enc.yaml").resolve()
    steps = selected_steps(args)

    deployment = Deployment(
        deploy_dir=deploy_dir,
        scenario=args.scenario,
        provider=provider,
        secrets=secrets,
        age_key=args.key.resolve() if args.key else None,
        wireguard_dir=(args.wireguard_dir or deploy_dir.parent / "Wireguard" / args.scenario).resolve(),
        workspace=args.workspace,
        extra_vars=args.extra_vars,
        dry_run=args.dry_run,
    )
    try:
        deployment.deploy(steps, assume_yes=args.yes)
    except StepError as e:
        fail(str(e))
    except KeyboardInterrupt:
        fail("interrupted")
