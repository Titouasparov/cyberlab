#!/usr/bin/python

import pexpect
import time
import sys
import os

var_vm_name = os.getenv("VM_NAME", "vyos")
var_ssh_password = os.getenv("VM_PASSWORD", "vyos")

install_process = pexpect.spawn('su', ['-', 'vyos'], logfile=sys.stdout, encoding='utf-8')

install_process.expect(r'\$')
time.sleep(0.5)

install_process.sendline('install image')

# 1. Confirmer l'installation
install_process.expect("Would you like to continue")
time.sleep(0.2)
install_process.sendline("Yes")

# 2. Nom de l'image
install_process.expect("What would you like to name this image")
time.sleep(0.2)
install_process.sendline(var_vm_name)

# 3. Mot de passe
install_process.expect("password")
time.sleep(0.2)
install_process.sendline(var_ssh_password)

# 4. Confirmation du mot de passe
install_process.expect("password")
time.sleep(0.2)
install_process.sendline(var_ssh_password)

# 5. Choix de la console par défaut
install_process.expect("console should be used")
time.sleep(0.2)
install_process.sendline("")

# 6. Choix du disque (sda/vda)
install_process.expect("Which one should be used")
time.sleep(0.2)
install_process.sendline("")

# 7. Avertissement d'effacement des données
install_process.expect("Continue")
time.sleep(0.2)
install_process.sendline("Yes")

# 8. Utiliser tout l'espace libre
install_process.expect("Would you like to use all the free space")
time.sleep(0.2)
install_process.sendline("Yes")

# 9. Choose boot partition
time.sleep(3)
install_process.sendline("")
# try:
#     install_process.expect(r"Which file would you like as boot config", timeout=10)
#     time.sleep(0.2)
#     install_process.sendline("")  # Valide le choix par défaut (1)
# except pexpect.exceptions.TIMEOUT:
#     print("--- ERREUR DE TIMEOUT ---")
#     print("Texte capturé avant le blocage :")
#     print(install_process.before)
#     raise

install_process.expect("installed successfully")
install_process.sendline("exit")