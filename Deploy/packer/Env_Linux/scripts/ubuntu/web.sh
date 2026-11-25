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

node --version
php --version | head -1
composer --version
