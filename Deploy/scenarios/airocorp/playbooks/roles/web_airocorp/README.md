web_airocorp
============

Deploys the Airocorp Laravel application (`files/airocorp.tar.gz`) behind Apache + mod_php, in HTTPS
with a self-signed certificate, on Ubuntu (PHP 8.5 from the distribution).

The database is chosen with `db_engine`:

| `db_engine` | Database | Created by |
|---|---|---|
| `mariadb` (default) | local MariaDB | this role (`tasks/mariadb_setup.yml`) |
| `mssql` | SQL Server of the lab (`mssql_servers`) | the `mssql` role, which must run first; this role only installs the ODBC driver and the PHP extensions (`tasks/mssql_setup.yml`) |

With `mssql`, `db_user` / `db_password` are the SQL login of the `mssql` role, and it needs
`db_ddladmin` on the database: `php artisan migrate:fresh` creates and drops the tables.

The `.env` of the archive is not extracted: `templates/env.j2` writes it from the inventory
(`db_name`, `db_user`, `db_password`) and from `tasks/<db_engine>_setup.yml` (`web_db`).
