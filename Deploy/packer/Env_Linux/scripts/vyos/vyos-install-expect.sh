#!/bin/bash
set -e
set -x

# Le fichier a déjà été transféré par Packer dans /tmp/
chmod 0700 /tmp/install-image.py

# Exécution du script d'installation
python3 /tmp/install-image.py