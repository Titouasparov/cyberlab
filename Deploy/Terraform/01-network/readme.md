# Overview

This module creates the following structure:

1. One zone called `lab_zone`
2. It will iterates over VNETs in this zone and create each vnet defined in the `.tfvars` (map structure)
3. For each vnet we can set a subnet list (will not work if vlan aware)
4. configure the snat with the `snat parameter`
5. Set the dhcp per vnet (will not work with vlan aware)

![[Pasted image 20261013221303.png]]

The code will produce 3 vnets
- vnmgmt => snat + dhcp 
- vndmz => dhcp
- vnintra => dhcp
# Use

Create the network structure:
```
terraform apply -var-file="..\global.tfvars"
```