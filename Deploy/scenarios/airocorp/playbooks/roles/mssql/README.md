mssql
=====

Installs SQL Server 2022 on Windows, then configures it in two independent steps:

| Step | Tasks | Runs when |
|---|---|---|
| Install | `install.yml` | always (skipped if the service already exists) |
| Impersonation chain | `impersonation.yml` | `mssql_impersonate_login` is defined |
| Databases and roles | `databases.yml` | `mssql_databases` is not empty |

Each step can run on its own with `import_role` and `tasks_from`. The impersonation step creates the
SQL login `mssql_impersonate_login`: run it before a database that gives this login a role.

The SQL runs through `files/invoke_sql.ps1`, as `sa`. The values (logins, passwords, names) are SQL
parameters, never concatenated into the SQL. Each step reports `changed` only when it changed something.

Variables
---------

| Variable | Default | Description |
|---|---|---|
| `sa_password` | see `defaults/main.yml` | password of `sa` (mixed mode) |
| `mssql_service_account` | inventory | gMSA running the service, without domain nor `$` |
| `mssql_service_login` | `<NETBIOS>\<mssql_service_account>$` | its login |
| `mssql_impersonate_login` / `mssql_impersonate_password` | undefined | SQL login that can impersonate the service account, which can impersonate `sa` |
| `mssql_databases` | `[]` | `- name: <db>` with `members: [{login: <existing login>, roles: [db_datareader, ...]}]` |

Example
-------

```yaml
mssql_impersonate_login: app_airocorp
mssql_impersonate_password: "..."
mssql_databases:
  - name: airocorp
    members:
      - login: app_airocorp
        roles: [db_datareader, db_datawriter]
```
