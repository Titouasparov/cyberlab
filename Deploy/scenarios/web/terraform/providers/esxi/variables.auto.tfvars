datastore = "datastore1"

# Name of each template on the ESXi, imported once by common/Terraform/providers/esxi/templates
templates = {
  vyos          = "template-vyos-router"
  ubuntu        = "template-ubuntu-server"
  ubuntu-web    = "template-ubuntu-web"
  ubuntu-docker = "template-ubuntu-docker"
}
