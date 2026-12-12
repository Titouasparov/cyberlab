"""Secrets of the hypervisors, kept encrypted by sops in Deploy/secrets.enc.yaml.

The ones a deployment needs and that are missing are asked once and stored encrypted: the file is
created when it does not exist, otherwise only the missing entry is added. Decrypted, they are only
handed to Terraform as a var file that lives during the apply.
"""

from contextlib import contextmanager
from getpass import getpass
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

# What Terraform reads, per provider: where it lives in the file, and its fields
# (ESXi: variables.tf of the esxi root; Proxmox: both 01-network and 02-vms)
FIELDS = {
    "esxi": ("esxi_host", "username", "password"),
    "proxmox": ("url", "node_name", "user", "password", "token_id", "token", "host"),
}
HIDDEN = {"password", "token"}
PROMPTS = {
    "esxi_host": "ESXi address",
    "username": "ESXi user",
    "password": "password",
    "url": "Proxmox API URL (https://<host>:8006/)",
    "node_name": "Proxmox node name",
    "user": "Proxmox user (root@pam)",
    "token_id": "API token id (user@realm!name)",
    "token": "API token secret",
    "host": "Proxmox SSH address",
}


def sops_env(age_key: Path | None):
    env = os.environ.copy()
    if age_key:
        env["SOPS_AGE_KEY_FILE"] = str(age_key)
    return env


def sops(args, age_key: Path | None, stdin: bytes | None = None) -> bytes:
    result = subprocess.run(["sops", *args], input=stdin, capture_output=True, env=sops_env(age_key))
    if result.returncode != 0:
        print(result.stderr.decode(), file=sys.stderr, end="")
        raise subprocess.CalledProcessError(result.returncode, result.args)
    return result.stdout


def decrypt(secrets_path: Path, age_key: Path | None) -> bytes:
    return sops(["-d", "--output-type", "json", str(secrets_path)], age_key)


def entry_path(provider: str, workspace: str) -> list[str]:
    """Keys leading to the entry of the provider: one ESXi per Terraform workspace."""
    return ["esxi_hosts", workspace] if provider == "esxi" else ["proxmox"]


def missing_fields(secrets: dict, provider: str, workspace: str) -> tuple[list[str], dict, list[str]]:
    """(keys of the entry, what it already holds, fields still missing)."""
    keys = entry_path(provider, workspace)
    entry = secrets
    for key in keys:
        entry = entry.get(key) if isinstance(entry, dict) else None
    entry = entry if isinstance(entry, dict) else {}
    return keys, entry, [field for field in FIELDS[provider] if not entry.get(field)]


def ask(fields) -> dict:
    values = {}
    for field in fields:
        prompt = f"  {PROMPTS.get(field, field)}: "
        while not values.get(field):
            # A secret is not echoed, and never passed on a command line either
            values[field] = (getpass(prompt) if field in HIDDEN else input(prompt)).strip()
    return values


def age_recipient(age_key: Path | None) -> str:
    """Public key the new file is encrypted to: the one of the key sops decrypts with."""
    key_file = age_key or os.environ.get("SOPS_AGE_KEY_FILE")
    if not key_file:
        config = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
        key_file = config / "sops" / "age" / "keys.txt"
    key_file = Path(key_file)
    if key_file.exists():
        result = subprocess.run(["age-keygen", "-y", str(key_file)], capture_output=True, text=True)
        if result.returncode == 0 and result.stdout.strip():
            return result.stdout.strip().splitlines()[0]
    recipient = input(f"No age key in {key_file}. Public key (age1...) to encrypt to: ").strip()
    if not recipient.startswith("age1"):
        raise ValueError("not an age public key")
    return recipient


def ensure_secrets(secrets_path: Path, provider: str, workspace: str, age_key: Path | None, dry_run: bool):
    """Asks the secrets of the provider that the file lacks, and stores them encrypted."""
    secrets = json.loads(decrypt(secrets_path, age_key)) if secrets_path.exists() else {}
    keys, entry, missing = missing_fields(secrets, provider, workspace)
    if not missing:
        return

    where = ".".join(keys)
    if dry_run:
        print(f"  (dry-run) would ask {where}: {', '.join(missing)}")
        return
    if not sys.stdin.isatty():
        raise ValueError(f"{secrets_path} lacks {where} ({', '.join(missing)}) and there is no terminal to ask")

    print(f"Secrets missing in {secrets_path}: {where}")
    entry = {**entry, **ask(missing)}

    if secrets_path.exists():
        # Only this entry changes; the value goes through stdin, never through the process list
        index = "".join(f'["{key}"]' for key in keys)
        sops(["set", "--value-stdin", str(secrets_path), index], age_key, stdin=json.dumps(entry).encode())
    else:
        document = entry
        for key in reversed(keys):
            document = {key: document}
        encrypted = sops(
            ["encrypt", "--age", age_recipient(age_key), "--filename-override", str(secrets_path),
             "--input-type", "json", "--output-type", "yaml"],
            age_key,
            stdin=json.dumps(document).encode(),
        )
        secrets_path.parent.mkdir(parents=True, exist_ok=True)
        secrets_path.write_bytes(encrypted)
    print(f"  stored encrypted in {secrets_path}")


@contextmanager
def decrypted_var_file(secrets_path: Path, age_key: Path | None = None):
    """Yields a JSON var file decrypted by sops, readable by its owner only, removed afterwards."""
    plaintext = decrypt(secrets_path, age_key)
    # mkstemp creates the file with mode 600 and a name nobody can guess, unlike a fixed /tmp path
    fd, path = tempfile.mkstemp(prefix="cyberlab-vars-", suffix=".json")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(plaintext)
        yield Path(path)
    finally:
        os.unlink(path)
