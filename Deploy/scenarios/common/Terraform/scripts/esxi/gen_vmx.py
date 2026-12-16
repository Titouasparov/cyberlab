#!/usr/bin/env python3
"""Write the vmx of every lab VM, for a clone made by hand in the ESXi host client (no SSH).

Does what clone.sh.tftpl does on the ESXi: the template's vmx, minus the lines specific to the
template, plus the lines of the VM (name, CPU, memory, NICs with their MAC, guestinfo).

    terraform apply -refresh-only
    terraform output -json vmx > vmx.json
    gen_vmx.py vmx.json out/ [templates/]

templates/ holds the vmx of each imported template (<template>.vmx), as the ESXi writes it when it
imports the Packer OVA. Defaults to the templates/ folder next to this script, downloaded from
datastore1 of an ESXi 7.0.3: fetch them again if a template's hardware changes.
Writes out/<vm>/<vm>.vmx. In the host client, for each VM: create the folder <vm>,
copy <template>/<template>.vmdk into it under the same name, upload <vm>.vmx, then Register VM.
"""
import json
import re
import sys
from pathlib import Path

# Same lines as the grep of clone.sh.tftpl: they are set again from the VM's settings
DROPPED = re.compile(
    r"^(displayName|firmware|numvcpus|cpuid\.coresPerSocket|memSize|vc\.uuid|sched\.swap\.derivedName"
    r"|msg\.autoAnswer|nvram)\s*=|^(ethernet\d+|guestinfo|uuid|migrate)\.",
    re.IGNORECASE,
)


def main(vmx_json, out_dir, templates_dir=Path(__file__).parent / "templates"):
    data = json.loads(Path(vmx_json).read_text())
    # Accepts `terraform output -json vmx` as well as the whole `terraform output -json`
    if "vmx" in data and "value" in data["vmx"]:
        data = data["vmx"]["value"]

    for name, vm in sorted(data.items()):
        settings = {k: v for k, v in vm["settings"].items() if v is not None}
        template = Path(templates_dir, f"{vm['template']}.vmx").read_text().splitlines()

        lines = [l for l in template if l.strip() and not DROPPED.match(l)]
        if "guestOS" in settings:
            lines = [l for l in lines if not re.match(r"^guestOS\s*=", l, re.IGNORECASE)]
        lines += [f'{key} = "{value}"' for key, value in settings.items()]

        target = Path(out_dir, name, f"{name}.vmx")
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("\n".join(lines) + "\n")
        print(f"{target}  <- copy {vm['template']}/{vm['template']}.vmdk")


if __name__ == "__main__":
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    main(*sys.argv[1:])
