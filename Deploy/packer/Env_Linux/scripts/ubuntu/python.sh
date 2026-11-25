#!/bin/bash
# Python runtime: the interpreter, pip and venv. Separate from the templates that need it so a
# future one can bake Python in without dragging Docker along.
# Ubuntu ships python3 in the base, so this mostly adds pip and venv -- and pins the fact that a
# scenario may rely on them without the internet being open at deployment time.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends python3 python3-pip python3-venv

python3 --version
python3 -m venv --help >/dev/null
