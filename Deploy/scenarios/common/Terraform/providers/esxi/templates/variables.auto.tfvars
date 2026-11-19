datastore = "datastore1"

templates = {
  vyos = {
    name = "template-vyos-router"
    ova  = "../../../../../../packer/Env_Linux/output/template-vyos-router/template-vyos-router.ova"
  }
  ubuntu = {
    name = "template-ubuntu-server"
    ova  = "../../../../../../packer/Env_Linux/output/template-ubuntu-server/template-ubuntu-server.ova"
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
}
