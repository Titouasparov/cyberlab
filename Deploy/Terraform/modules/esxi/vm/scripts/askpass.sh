#!/bin/sh
# Called by ssh (SSH_ASKPASS) when no key is accepted by the ESXi
printf '%s\n' "$ESXI_PASSWORD"
