datastore = "datastore1"


templates = {
  vyos = {
    name = "tpl-vyos-router"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Linux/output/tpl-vyos-router/tpl-vyos-router.ova"
  }
  # Same base, with the runtimes of a family baked in: see packer/Env_Linux/scripts/ubuntu
  ubuntu-web = {
    name = "tpl-ubuntu-web"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Linux/output/tpl-ubuntu-web/tpl-ubuntu-web.ova"
  }
  winserver2022 = {
    name = "tpl-win2022-server"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Windows/output/tpl-win2022-server/tpl-win2022-server.ova"
  }
  winEnterprise = {
    name = "tpl-win2022-enterprise"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Windows/output/tpl-win2022-enterprise/tpl-win2022-enterprise.ova"
  }
  winserver2022-mssql = {
    name = "tpl-win2022-mssql"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Windows/output/tpl-win2022-mssql/tpl-win2022-mssql.ova"
  }
  ubuntu-docker = {
    name = "tpl-ubuntu-docker"
    ova  = "/home/dev/cyberlab/Deploy/packer/Env_Linux/output/tpl-ubuntu-docker/tpl-ubuntu-docker.ova"
  }
}