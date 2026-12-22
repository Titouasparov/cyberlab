#!/bin/bash
# Runtimes of the web scenarios: Apache, PHP and its extensions, MariaDB, Composer and Node.
# Only runtimes -- the application, its database and its content are deployed by the
# web_airocorp role, which checks every one of these and installs what is missing. Keeping them
# here is what lets a lab be deployed with the internet already closed.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update

# Same list as web_airocorp/tasks/main.yml steps 2 and 3, and mariadb_setup.yml
apt-get install -y --no-install-recommends \
  ca-certificates curl git unzip \
  apache2 libapache2-mod-php8.5 \
  php8.5 php8.5-cli php8.5-xml php8.5-mbstring php8.5-curl php8.5-zip php8.5-bcmath php8.5-gd \
  php8.5-mysql \
  mariadb-server python3-pymysql

# The modules the vhost of the application needs
a2enmod rewrite ssl headers

# Composer, at the same place the role expects it
php -r "copy('https://getcomposer.org/installer', '/tmp/composer-setup.php');"
php /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer
rm -f /tmp/composer-setup.php

# Node from the distribution rather than NVM: one version, on PATH, for every account. The role
# falls back to NVM when it does not find a recent enough node
apt-get install -y --no-install-recommends nodejs npm

# --- MSSQL client: ODBC driver 18 + PHP sqlsrv/pdo_sqlsrv, built with PIE.
# Same as web_airocorp/tasks/mssql_setup.yml; that task stays as an idempotent fallback.
. /etc/os-release
curl -fsSL -o /tmp/ms-prod.deb \
  "https://packages.microsoft.com/config/ubuntu/${VERSION_ID}/packages-microsoft-prod.deb"
dpkg -i /tmp/ms-prod.deb && rm -f /tmp/ms-prod.deb
apt-get update

# ODBC driver + the toolchain PIE needs to compile the C++ extensions
ACCEPT_EULA=Y apt-get install -y --no-install-recommends \
  msodbcsql18 unixodbc-dev php8.5-dev g++ make

# PIE (replaces PECL), then build + install the two extensions
curl -fsSL -o /usr/local/bin/pie \
  "https://github.com/php/pie/releases/download/1.5.5/pie.phar"
chmod 0755 /usr/local/bin/pie
for ext in sqlsrv pdo_sqlsrv; do
  pie install --no-interaction --with-php-config=/usr/bin/php-config8.5 "microsoft/${ext}:5.13.3"
done

node --version
php --version | head -1
composer --version
php -m | grep -E 'sqlsrv|pdo_sqlsrv'
