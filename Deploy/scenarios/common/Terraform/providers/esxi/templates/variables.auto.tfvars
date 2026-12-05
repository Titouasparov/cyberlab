datastore = "datastore1"


templates = {
  vyos = {
    name = "template-vyos-router"
    ova  = "../../../../../../packer/Env_Linux/output/template-vyos-router/template-vyos-router.ova"
  }
  # Same base, with the runtimes of a family baked in: see packer/Env_Linux/scripts/ubuntu
  ubuntu-web = {
    name = "template-ubuntu-web"
    ova  = "../../../../../../packer/Env_Linux/output/template-ubuntu-web/template-ubuntu-web.ova"
  }
  winserver2022 = {
    name = "tpl-win2022-server"
    ova  = "../../../../../../packer/Env_Windows/output/tpl-win2022-server/tpl-win2022-server.ova"
  }
  winEnterprise = {
    name = "tpl-win2022-enterprise"
    ova  = "../../../../../../packer/Env_Windows/output/wk-win/wk-win.ova"
  }
  winserver2022-mssql = {
    name = "tpl-win2022-mssql"
    ova  = "../../../../../../packer/Env_Windows/output/tpl-win2022-mssql/tpl-win2022-mssql.ova"
  }
  ubuntu-docker = {
    name = "tpl-ubuntu-docker"
    ova  = "../../../../../../packer/Env_Linux/output/template-ubuntu-docker/template-ubuntu-docker.ova"
  }
}