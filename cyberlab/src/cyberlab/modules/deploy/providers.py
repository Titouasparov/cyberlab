"""Hypervisors a lab can be deployed on.

What differs between them is only where their Terraform roots live: the scenarios themselves are
deployed the same way on both, so nothing here depends on a scenario.
"""

from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Provider:
    name: str
    apply_roots: tuple[str, ...]
    output_root: str

    def root(self, scenario_dir: Path, sub: str) -> Path:
        return scenario_dir / "terraform" / "providers" / self.name / sub


PROVIDERS = {
    "esxi": Provider("esxi", apply_roots=("",), output_root=""),
    "proxmox": Provider("proxmox", apply_roots=("01-network", "02-vms"), output_root="02-vms"),
}
