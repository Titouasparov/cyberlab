
# Install

see https://getsops.io/docs/installation/
```bash
sudo apt install age # encryption tool
```


# Encrypt

Gen the key
```bash
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
```

Create the vault
```bash
sops --age="$SOPS_AGE_KEY" secrets.enc.env
```

Edit vault 
```bash
sops edit <vault>
```

see https://getsops.io/docs/usage/advanced/