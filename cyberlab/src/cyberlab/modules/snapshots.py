"""Snapshots of a deployed lab: one reset point per VM, taken once Ansible is done.

Reverting to it brings back a configured lab in the time of a boot, instead of replaying Terraform
and Ansible. The facts (`terraform output -json lab`) say which VMs belong to which group, so a
group can be reset alone; the connection details come from the decrypted `secrets.enc.yaml`.
"""

import argparse
import json
import os
import re
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import paramiko

DEFAULT_NAME = "base"
DEFAULT_DESCRIPTION = "Lab deployed and configured, reset point"
# Windows can install updates on its way down: leave it time before giving up
SHUTDOWN_TIMEOUT = 900


def setup_parser(parser):
    """create / list / revert / delete, each with the same connection arguments."""
    common = argparse.ArgumentParser(add_help=False)
    common.add_argument(
        "--facts",
        dest="facts",
        default="-",
        help="Output of `terraform output -json lab` (default: stdin)",
    )
    common.add_argument(
        "--provider",
        dest="provider",
        default="esxi",
        choices=["esxi", "proxmox"],
        help="Hypervisor holding the lab (default: esxi)",
    )
    common.add_argument(
        "--secrets",
        dest="secrets",
        default=None,
        help="JSON of the decrypted secrets: sops --output-type json -d secrets.enc.yaml (required)",
    )
    common.add_argument(
        "--name",
        dest="name",
        default=DEFAULT_NAME,
        help=f"Name of the snapshot (default: {DEFAULT_NAME})",
    )
    common.add_argument(
        "--group",
        dest="group",
        default=None,
        help="Only the VMs of this group, its router included (default: every VM)",
    )
    common.add_argument(
        "--only",
        dest="only",
        action="append",
        default=None,
        metavar="MACHINE",
        help="Only this machine, by its name in lab.json (dmz01) or its VM name (alpha-dmz01). Repeatable",
    )

    actions = parser.add_subparsers(dest="action", required=True)

    create = actions.add_parser("create", parents=[common], help="Take the snapshot of each VM")
    create.add_argument(
        "--description", dest="description", default=DEFAULT_DESCRIPTION, help="Description"
    )
    create.add_argument(
        "--memory",
        dest="memory",
        action="store_true",
        help="Include the RAM: reverting gives a running lab, but it costs the RAM of every VM on the datastore",
    )
    create.add_argument(
        "--allow-running",
        dest="allow_running",
        action="store_true",
        help="Snapshot the VMs that are powered on without their RAM. Their disks are only crash consistent",
    )
    create.add_argument(
        "--shutdown",
        dest="shutdown",
        action="store_true",
        help="Shut the running VMs down from their guest, snapshot them, then start them again",
    )

    actions.add_parser("list", parents=[common], help="Show the snapshots of each VM")

    revert = actions.add_parser("revert", parents=[common], help="Put every VM back to the snapshot")
    revert.add_argument(
        "--include-border",
        dest="include_border",
        action="store_true",
        help="Revert the border too. It loses the WireGuard peers added since the snapshot: run lab-vpn and the vyos step again",
    )

    actions.add_parser("delete", parents=[common], help="Remove the snapshot from each VM")


class EsxiProvider:
    """Talks to the ESXi over SSH, with vim-cmd: the host has no API we can reach otherwise."""

    def __init__(self, server, username, password):
        self.ssh = paramiko.SSHClient()
        self.username = username
        self.password = password
        self.server = server
        self.currentSnapshots = {}
        self.current_vms = {}
        self.initSsh()

    def initSsh(self):
        self.ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        # The ESXi only takes the password: an agent key would be tried first and slow the connection
        self.ssh.connect(
            self.server,
            username=self.username,
            password=self.password,
            look_for_keys=False,
            allow_agent=False,
            timeout=30,
        )

    def close(self):
        self.ssh.close()

    def command(self, command):
        """Runs a command and returns its stdout. Raises on a non-zero exit code."""
        _, stdout, stderr = self.ssh.exec_command(command)
        output = stdout.read().decode()
        code = stdout.channel.recv_exit_status()
        if code != 0:
            raise RuntimeError(f"{command} exited with {code}: {stderr.read().decode().strip()}")
        return output

    def getCurrentVms(self):
        """Name => vm_id of every VM registered on the host."""
        output = self.command("vim-cmd vmsvc/getallvms")
        # One header line, then one line per VM: "<vmid> <name> <file> <guest os> <version> …"
        for line in output.splitlines()[1:]:
            parts = line.split()
            if not parts or not parts[0].isdigit():
                continue
            vm_id = parts[0]
            name = parts[1]
            self.current_vms.setdefault(name, {})["vm_id"] = vm_id
        return self.current_vms

    def getCurrentSnapshots(self):
        """Name of the VM => { name of the snapshot: id }."""
        if not self.current_vms:
            self.getCurrentVms()
        for name, vm in self.current_vms.items():
            output = self.command(f"vim-cmd vmsvc/snapshot.get {vm['vm_id']}")
            snapshots = {}
            lines = output.splitlines()
            # "--Snapshot Name        : base" then "--Snapshot Id        : 1", in that order.
            # The number of spaces before the colon is not the same on both lines
            for index, line in enumerate(lines):
                matchName = re.match(r"-+Snapshot Name +: (?P<name>.*?)\s*$", line)
                if not matchName or index + 1 >= len(lines):
                    continue
                matchId = re.match(r"-+Snapshot Id +: (?P<id>\d+)", lines[index + 1])
                if matchId:
                    snapshots[matchName.group("name")] = matchId.group("id")
            self.currentSnapshots[name] = snapshots
        return self.currentSnapshots

    def poweredOn(self, name):
        state = self.command(f"vim-cmd vmsvc/power.getstate {self.current_vms[name]['vm_id']}")
        return "Powered on" in state

    def shutdown(self, name):
        # Through VMware Tools, so the guest stops its services, unlike power.off
        self.command(f"vim-cmd vmsvc/power.shutdown {self.current_vms[name]['vm_id']}")

    def powerOn(self, name):
        self.command(f"vim-cmd vmsvc/power.on {self.current_vms[name]['vm_id']}")

    def createSnapshot(self, name, snapshot, description, memory):
        if snapshot in self.currentSnapshots.get(name, {}):
            return False
        # snapshot.create vmid [name] [description] [includeMemory] [quiesced]
        self.command(
            f"vim-cmd vmsvc/snapshot.create {self.current_vms[name]['vm_id']} "
            f"{shell_quote(snapshot)} {shell_quote(description)} {1 if memory else 0} 0"
        )
        return True

    def revertSnapshot(self, name, snapshot):
        snapshot_id = self.currentSnapshots.get(name, {}).get(snapshot)
        if snapshot_id is None:
            return False
        # The VM is left in the power state of the snapshot: suppressPowerOn = 0
        self.command(
            f"vim-cmd vmsvc/snapshot.revert {self.current_vms[name]['vm_id']} {snapshot_id} 0"
        )
        return True

    def deleteSnapshot(self, name, snapshot):
        snapshot_id = self.currentSnapshots.get(name, {}).get(snapshot)
        if snapshot_id is None:
            return False
        self.command(
            f"vim-cmd vmsvc/snapshot.remove {self.current_vms[name]['vm_id']} {snapshot_id}"
        )
        return True


class ProxmoxProvider:
    """Talks to the Proxmox API: the bpg provider has no snapshot resource, and neither do we."""

    def __init__(self, api_url, token_id, token, node):
        self.api_url = api_url.rstrip("/")
        self.token = f"{token_id}={token}"
        self.node = node
        self.context = ssl._create_unverified_context()
        self.currentSnapshots = {}
        self.current_vms = {}

    def close(self):
        pass

    def request(self, path, method="GET", data=None):
        url = f"{self.api_url}/nodes/{self.node}/qemu{path}"
        body = urllib.parse.urlencode(data).encode() if data else None
        request = urllib.request.Request(
            url, data=body, method=method, headers={"Authorization": f"PVEAPIToken={self.token}"}
        )
        with urllib.request.urlopen(request, context=self.context, timeout=30) as answer:
            return json.load(answer)["data"]

    def waitTask(self, upid, timeout=600):
        """A write returns a task id and comes back at once: a rollback takes a while to finish."""
        if not isinstance(upid, str):
            return
        deadline = time.monotonic() + timeout
        quoted = urllib.parse.quote(upid, safe="")
        while time.monotonic() < deadline:
            url = f"{self.api_url}/nodes/{self.node}/tasks/{quoted}/status"
            request = urllib.request.Request(
                url, headers={"Authorization": f"PVEAPIToken={self.token}"}
            )
            with urllib.request.urlopen(request, context=self.context, timeout=30) as answer:
                status = json.load(answer)["data"]
            if status.get("status") == "stopped":
                if status.get("exitstatus") != "OK":
                    raise RuntimeError(f"{upid}: {status.get('exitstatus')}")
                return
            time.sleep(2)
        raise RuntimeError(f"{upid} still running after {timeout}s")

    def getCurrentVms(self):
        for vm in self.request(""):
            # A VM with no name set is not one of ours, and the API leaves the key out entirely
            name = vm.get("name")
            if not name:
                continue
            self.current_vms.setdefault(name, {})["vm_id"] = vm["vmid"]
        return self.current_vms

    def getCurrentSnapshots(self):
        if not self.current_vms:
            self.getCurrentVms()
        for name, vm in self.current_vms.items():
            # "current" is the running state, which Proxmox lists next to the real snapshots
            self.currentSnapshots[name] = {
                snapshot["name"]: snapshot["name"]
                for snapshot in self.request(f"/{vm['vm_id']}/snapshot")
                if snapshot["name"] != "current"
            }
        return self.currentSnapshots

    def poweredOn(self, name):
        return self.request(f"/{self.current_vms[name]['vm_id']}/status/current")["status"] == "running"

    def shutdown(self, name):
        # ACPI, or the guest agent when there is one, so the guest stops its services, unlike stop.
        # The task is not awaited: the VMs go down together and their state is polled
        self.request(f"/{self.current_vms[name]['vm_id']}/status/shutdown", method="POST")

    def powerOn(self, name):
        self.waitTask(self.request(f"/{self.current_vms[name]['vm_id']}/status/start", method="POST"))

    def createSnapshot(self, name, snapshot, description, memory):
        if snapshot in self.currentSnapshots.get(name, {}):
            return False
        upid = self.request(
            f"/{self.current_vms[name]['vm_id']}/snapshot",
            method="POST",
            data={"snapname": snapshot, "description": description, "vmstate": 1 if memory else 0},
        )
        self.waitTask(upid)
        return True

    def revertSnapshot(self, name, snapshot):
        if snapshot not in self.currentSnapshots.get(name, {}):
            return False
        upid = self.request(
            f"/{self.current_vms[name]['vm_id']}/snapshot/{urllib.parse.quote(snapshot)}/rollback",
            method="POST",
        )
        self.waitTask(upid)
        return True

    def deleteSnapshot(self, name, snapshot):
        if snapshot not in self.currentSnapshots.get(name, {}):
            return False
        upid = self.request(
            f"/{self.current_vms[name]['vm_id']}/snapshot/{urllib.parse.quote(snapshot)}",
            method="DELETE",
        )
        self.waitTask(upid)
        return True


def shell_quote(value):
    """Single quotes for the ESXi shell: a snapshot name or a description comes from the user."""
    return "'" + str(value).replace("'", "'\"'\"'") + "'"


def shut_down(provider, names, timeout=None):
    """Asks every VM to shut down, then waits until none is powered on."""
    timeout = SHUTDOWN_TIMEOUT if timeout is None else timeout
    for name in names:
        print(f"  {name:<24} shutting down")
        provider.shutdown(name)
    deadline = time.monotonic() + timeout
    while True:
        names = [name for name in names if provider.poweredOn(name)]
        if not names:
            return
        if time.monotonic() > deadline:
            raise RuntimeError(f"still powered on after {timeout}s: {', '.join(names)}")
        time.sleep(5)


def power_on(provider, names):
    """Starts again the VMs that were shut down, those that already are left alone."""
    for name in names:
        if not provider.poweredOn(name):
            provider.powerOn(name)
            print(f"  {name:<24} started")


def provider_of(args, secrets, workspace=None):
    """The provider named on the command line, built from the decrypted secrets."""
    if args.provider == "esxi":
        hosts = secrets.get("esxi_hosts")
        if hosts is None:
            # Secrets written before the hosts were keyed by Terraform workspace
            esxi = secrets["esxi"]
        else:
            # Same key as the Terraform workspace, so the snapshots follow the lab that was applied
            workspace = workspace or os.environ.get("TF_WORKSPACE")
            if workspace is None and len(hosts) == 1:
                workspace = next(iter(hosts))
            if workspace not in hosts:
                raise SystemExit(
                    f"Set TF_WORKSPACE to the ESXi to act on, one of: {', '.join(sorted(hosts))}"
                )
            esxi = hosts[workspace]
        return EsxiProvider(esxi["esxi_host"], esxi["username"], esxi["password"])
    proxmox = secrets["proxmox"]
    # Terraform's url has no /api2/json: the API is below it
    api_url = proxmox.get("api_url") or proxmox["url"].rstrip("/") + "/api2/json"
    return ProxmoxProvider(
        api_url, proxmox["token_id"], proxmox["token"], proxmox["node_name"]
    )


def targets_of(args, facts):
    """The VMs to act on: every one of the lab, or only those of a group or of --only, border
    included or not. The key of a VM is "<group>/<machine>", or "border"."""
    selected = []
    for key, vm in facts.get("vms", {}).items():
        machine = key.split("/")[-1]
        if args.group is not None and vm["group"] != args.group:
            continue
        if args.only is not None and machine not in args.only and vm["name"] not in args.only:
            continue
        if vm["kind"] == "border" and args.action == "revert" and not args.include_border:
            continue
        selected.append(vm)
    return sorted(selected, key=lambda vm: vm["name"])


def run(args, facts=None, secrets=None, workspace=None):
    """facts and secrets are read from --facts and --secrets when not given (cyberlab deploy gives them)."""
    if facts is None:
        raw_facts = sys.stdin.read() if args.facts == "-" else Path(args.facts).read_text()
        facts = json.loads(raw_facts)
    if secrets is None:
        if args.secrets is None:
            print("Error: --secrets is required", file=sys.stderr)
            sys.exit(1)
        secrets = json.loads(Path(args.secrets).read_text())

    targets = targets_of(args, facts)
    if not targets:
        print("Error: no VM selected, check --group against groups.json", file=sys.stderr)
        sys.exit(1)

    provider = provider_of(args, secrets, workspace)
    stopped = []
    try:
        provider.getCurrentSnapshots()
        missing = [vm["name"] for vm in targets if vm["name"] not in provider.current_vms]
        if missing:
            print(f"Warning: not deployed on the host, skipped: {', '.join(missing)}", file=sys.stderr)
        targets = [vm for vm in targets if vm["name"] in provider.current_vms]

        if args.action == "list":
            for vm in targets:
                snapshots = provider.currentSnapshots.get(vm["name"], {})
                print(f"{vm['name']:<24} {', '.join(sorted(snapshots)) or '-'}")
            return

        if args.action == "create":
            # A snapshot of a running VM without its RAM is only crash consistent: SQL Server and the
            # DC then recover at the next boot, which is not the clean reset point we want.
            # A VM that already holds the snapshot is left as it is, running or not
            running = [
                vm["name"]
                for vm in targets
                if args.name not in provider.currentSnapshots.get(vm["name"], {})
                and provider.poweredOn(vm["name"])
            ]
            if running and args.shutdown and not args.memory:
                # Remembered before waiting: a VM that does go down is started again even on a timeout
                stopped = running
                shut_down(provider, running)
            elif running and not args.memory and not args.allow_running:
                print(
                    "Error: these VMs are powered on, so their disks would only be crash consistent:\n"
                    f"  {', '.join(running)}\n"
                    "Power the lab off for a clean reset point, or pass --shutdown to do it here, "
                    "--memory to keep their RAM, or --allow-running to take it anyway.",
                    file=sys.stderr,
                )
                sys.exit(1)

        done = []
        for vm in targets:
            if args.action == "create":
                changed = provider.createSnapshot(
                    vm["name"], args.name, args.description, args.memory
                )
            elif args.action == "revert":
                changed = provider.revertSnapshot(vm["name"], args.name)
            else:
                changed = provider.deleteSnapshot(vm["name"], args.name)
            if changed:
                status = "ok"
            elif args.action == "create":
                # Never replaced: delete it first to take it again
                status = "already there, kept"
            else:
                status = "nothing to do"
            print(f"  {vm['name']:<24} {status}")
            if changed:
                done.append(vm["name"])

        print(f"[+] {args.action}: {len(done)} VM(s) on {len(targets)} for snapshot '{args.name}'")
        if args.action == "revert" and done:
            print(
                "    The lab is back to the snapshot. A VM snapshotted without its RAM is powered "
                "off: start it from the host or the hypervisor UI."
            )
    finally:
        try:
            if stopped:
                power_on(provider, stopped)
        finally:
            provider.close()
