"""Finds the VyOS interfaces whose name does not follow the order of the NICs on the hypervisor."""
import re


def _position(output):
    """Position on the PCI bus, from the altname of the interface: enp6s19 or ens160."""
    match = re.search(r"altname en(?:p(\d+)s(\d+)|s(\d+))", output)
    if not match:
        return None
    bus, slot, single = match.groups()
    return (int(single), 0) if single else (int(bus), int(slot))


def vyos_nic_hw_ids(outputs, names):
    """Returns the hw-id commands that put the interfaces in the order of the NICs, if any is misplaced.

    VyOS names the interfaces at the first boot, without guaranteeing their order. outputs and names
    are the same length: the output of `show interfaces ethernet <name>` for each name.
    """
    nics = []
    for output in outputs:
        mac = re.search(r"link/ether ([0-9a-f:]{17})", output)
        position = _position(output)
        if not mac or position is None:
            return []
        nics.append((position, mac.group(1)))

    expected = [mac for _, mac in sorted(nics)]
    current = [mac for _, mac in nics]
    if expected == current:
        return []
    return [f"set interfaces ethernet {name} hw-id '{mac}'" for name, mac in zip(names, expected)]


class FilterModule:
    def filters(self):
        return {"vyos_nic_hw_ids": vyos_nic_hw_ids}
