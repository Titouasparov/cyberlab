
# Install terraform
```Powershell
choco install terraform
```

# Enable snippets on proxmox

For uploading `.ps1` files to be run by cloud init we need to use proxmox snippets:

Go to datacenter > storage > content > snippets

# Run terraform

```Terraform
terraform apply -var-file="variables.tfvars"
```