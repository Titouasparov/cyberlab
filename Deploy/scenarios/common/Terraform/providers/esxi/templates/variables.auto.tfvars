datastore = "datastore1"

template_dir_path = "/home/dev/cyberlab/Deploy/packer/output"


templates = {
  vyos = {
    name = "tpl-vyos-router"
  }
  # Same base, with the runtimes of a family baked in: see packer/Env_Linux/scripts/ubuntu
  ubuntu-web = {
    name = "tpl-ubuntu-web"
  }
  winserver2022 = {
    name = "tpl-win2022-server"
  }
  winEnterprise = {
    name = "tpl-win2022-enterprise"
  }
  winserver2022-mssql = {
    name = "tpl-win2022-mssql"
  }
  ubuntu-docker = {
    name = "tpl-ubuntu-docker"
  }
}