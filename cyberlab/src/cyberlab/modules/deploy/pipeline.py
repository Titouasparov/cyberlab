"""The steps of a deployment, the same for every scenario (see Deploy/Deployment.md).

A scenario is described by its own files, never by code here:
- scenarios/<name>/terraform/providers/<provider>/  the providers it can be deployed on
- scenarios/<name>/ansible/playbooks/site.yaml      what configures its machines
- scenarios/<name>/ansible/playbooks/flags.yaml     present when it hands out flags

The last step, snapshot, shuts the lab down, takes the `base` reset point of every VM and starts it again.
"""

import argparse
from contextlib import nullcontext
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys

import paramiko

from cyberlab.modules import flags, lab_vpn, snapshots
from cyberlab.modules.deploy.providers import Provider
from cyberlab.modules.deploy.secrets import decrypt, decrypted_var_file, ensure_secrets

STEPS = ("terraform", "vpn", "network", "admin-vpn", "flags", "playbooks", "snapshot")

ADMIN_INTERFACE = "lab-admin"


class StepError(Exception):
    pass


def module_args(module, argv):
    """Arguments of another cyberlab command, with its own defaults."""
    parser = argparse.ArgumentParser()
    module.setup_parser(parser)
    return parser.parse_args(argv)


class Deployment:
    def __init__(self, deploy_dir: Path, scenario: str, provider: Provider, secrets: Path,
                 age_key: Path | None, wireguard_dir: Path, workspace: str | None,
                 extra_vars: list[str], dry_run: bool):
        self.deploy_dir = deploy_dir
        self.scenario = scenario
        self.scenario_dir = deploy_dir / "scenarios" / scenario
        self.provider = provider
        self.secrets = secrets
        self.age_key = age_key
        self.wireguard_dir = wireguard_dir
        self.extra_vars = extra_vars
        self.dry_run = dry_run
        self._facts = None

        common = deploy_dir / "scenarios" / "common" / "ansible"
        self.ansible_inventories = [common / "inventory", self.scenario_dir / "ansible" / "inventory"]

        self.env = os.environ.copy()
        self.env["ANSIBLE_CONFIG"] = str(common / "ansible.cfg")
        # Tells the inventory plugin which Terraform root to read
        self.env["LAB_PROVIDER"] = provider.name
        if workspace:
            self.env["TF_WORKSPACE"] = workspace

    # --- helpers

    def run(self, cmd, read_only=False, **kwargs):
        """Runs a command from Deploy/, or only prints it in dry-run unless it changes nothing."""
        print(f"$ {shlex.join(str(c) for c in cmd)}", flush=True)
        if self.dry_run and not read_only:
            return None
        return subprocess.run(cmd, check=True, cwd=self.deploy_dir, env=self.env, **kwargs)

    def terraform(self, root: Path, *args, **kwargs):
        return self.run(["terraform", f"-chdir={root}", *args], **kwargs)

    def ansible_playbook(self) -> str:
        # The Deploy/ virtualenv holds the Ansible version and the collections the lab is tested with
        venv = self.deploy_dir / ".venv" / "bin" / "ansible-playbook"
        return str(venv) if venv.exists() else "ansible-playbook"

    def playbook(self, path: Path, extra_vars=()):
        cmd = [self.ansible_playbook()]
        for inventory in self.ansible_inventories:
            cmd += ["-i", inventory]
        cmd.append(path)
        for var in extra_vars:
            cmd += ["-e", var]
        self.run(cmd)

    def workspace(self) -> str:
        root = self.provider.root(self.scenario_dir, self.provider.output_root)
        result = self.terraform(root, "workspace", "show", read_only=True, capture_output=True, text=True)
        return result.stdout.strip()

    def facts(self) -> dict:
        """`terraform output -json lab`, read once per state."""
        if self._facts is None:
            root = self.provider.root(self.scenario_dir, self.provider.output_root)
            try:
                result = self.terraform(root, "output", "-json", "lab", read_only=True,
                                        capture_output=True, text=True)
                self._facts = json.loads(result.stdout)
            except (subprocess.CalledProcessError, json.JSONDecodeError):
                if not self.dry_run:
                    raise StepError("no `lab` output: run the terraform step first")
                # Nothing deployed yet: a dry-run still shows every step
                print("  (dry-run: no `lab` output yet, assuming a lab with a VPN)")
                self._facts = {"instance": "<instance>", "vpn": {"enabled": True}}
        return self._facts

    def vpn_enabled(self) -> bool:
        return bool((self.facts().get("vpn") or {}).get("enabled"))

    def ensure_secrets(self):
        """Missing secrets of this provider are asked once and stored encrypted."""
        try:
            ensure_secrets(self.secrets, self.provider.name, self.workspace(), self.age_key, self.dry_run)
        except ValueError as e:
            raise StepError(str(e))

    def missing_tools(self, steps) -> list[str]:
        needed = {"terraform"}
        if "snapshot" in steps:
            needed.add("sops")
        if "terraform" in steps:
            needed.add("sops")
            if not self.secrets.exists():
                needed.add("age-keygen")
        if {"network", "playbooks"} & set(steps) and self.ansible_playbook() == "ansible-playbook":
            needed.add("ansible-playbook")
        if "admin-vpn" in steps:
            needed |= {"sudo", "wg-quick"}
        return sorted(tool for tool in needed if shutil.which(tool) is None)

    # --- steps

    def step_terraform(self):
        self.ensure_secrets()
        # A dry-run never writes the decrypted secrets to disk
        secrets = nullcontext("<decrypted secrets>") if self.dry_run else decrypted_var_file(self.secrets, self.age_key)
        with secrets as var_file:
            for sub in self.provider.apply_roots:
                root = self.provider.root(self.scenario_dir, sub)
                self.terraform(root, "init", "-input=false")
                self.terraform(root, "apply", "-parallelism=4", f"-var-file={var_file}",
                               "-auto-approve", "-input=false")
        self._facts = None  # the state changed

    def step_vpn(self):
        if not self.vpn_enabled():
            print("  lab without a VPN: no profile to generate")
            return
        if self.dry_run:
            print(f"  (dry-run) cyberlab lab-vpn --output-dir {self.wireguard_dir}")
            return
        lab_vpn.run(module_args(lab_vpn, ["--output-dir", str(self.wireguard_dir)]), facts=self.facts())

    def step_network(self):
        self.playbook(self.deploy_dir / "scenarios" / "common" / "ansible" / "playbooks" / "lab_network.yaml")

    def step_admin_vpn(self):
        if not self.vpn_enabled():
            print("  lab without a VPN: the machines are reached through the WAN of the border")
            return
        profile = self.wireguard_dir / self.facts()["instance"] / "peers" / "admin" / "admin01.conf"
        if not self.dry_run and not profile.exists():
            raise StepError(f"{profile} does not exist: run the vpn step first")
        # /etc/wireguard rather than the home folder: AppArmor can keep wg-quick from reading it
        self.run(["sudo", "install", "-m", "600", profile, f"/etc/wireguard/{ADMIN_INTERFACE}.conf"])
        # Already up, for this lab or another one: restart it on the profile just installed
        if Path(f"/sys/class/net/{ADMIN_INTERFACE}").exists():
            self.run(["sudo", "wg-quick", "down", ADMIN_INTERFACE])
        self.run(["sudo", "wg-quick", "up", ADMIN_INTERFACE])

    def step_flags(self):
        output_dir = self.scenario_dir / "ansible"
        if not (output_dir / "playbooks" / "flags.yaml").exists():
            print("  this scenario hands out no flag")
            return
        if self.dry_run:
            print(f"  (dry-run) cyberlab flags --output-dir {output_dir}")
            return
        flags.run(module_args(flags, ["--output-dir", str(output_dir)]), facts=self.facts())

    def step_playbooks(self):
        self.playbook(self.scenario_dir / "ansible" / "playbooks" / "site.yaml", self.extra_vars)

    def step_snapshot(self):
        argv = ["create", "--provider", self.provider.name, "--name", snapshots.DEFAULT_NAME, "--shutdown"]
        if self.dry_run:
            print(f"  (dry-run) cyberlab snapshots {shlex.join(argv)}")
            return
        self.ensure_secrets()
        # Decrypted in memory only: the snapshots module takes the dict, no file is written
        secrets = json.loads(decrypt(self.secrets, self.age_key))
        try:
            snapshots.run(module_args(snapshots, argv), facts=self.facts(), secrets=secrets,
                          workspace=self.workspace())
        except SystemExit as e:
            # The module already printed why, unless the message is the exit code itself
            raise StepError(e.code if isinstance(e.code, str) else "no snapshot taken")
        except (RuntimeError, OSError, paramiko.SSHException) as e:
            raise StepError(str(e))

    # --- driver

    def deploy(self, steps, assume_yes=False):
        missing = self.missing_tools(steps)
        if missing:
            raise StepError(f"missing from PATH: {', '.join(missing)}")

        print(f"Scenario {self.scenario}, provider {self.provider.name}, workspace {self.workspace()}")
        print(f"Steps: {', '.join(steps)}")
        if "terraform" in steps and not (assume_yes or self.dry_run):
            # terraform apply runs with -auto-approve: the workspace picks the hypervisor
            if input("Apply on this workspace? [y/N] ").strip().lower() not in ("y", "yes"):
                raise StepError("cancelled")

        for step in steps:
            print(f"\n=== {step}", flush=True)
            try:
                getattr(self, f"step_{step.replace('-', '_')}")()
            except subprocess.CalledProcessError as e:
                raise StepError(f"step {step} failed (exit {e.returncode}), resume with --from {step}")
            except StepError as e:
                raise StepError(f"step {step}: {e}, resume with --from {step}")
