#!/bin/bash

echo "[Entrypoint]"

if [ -z "$( ls -A '/var/www/html' )"  ]; then 
  echo "[Entrypoint] installing cacti from github..."
  cd /var/www/html
  git clone -b 1.2.x  https://github.com/Cacti/cacti.git 
  cd /var/www/html/cacti/include
  cp config.php.dist config.php
  sed -i "s/^\(\$database_hostname *= *'\)[^']*'/\1$DB_ADDRESS'/" config.php
  sed -i "s/^\(\$database_username *= *'\)[^']*'/\1$DB_USER'/" config.php
  sed -i "s/^\(\$database_password *= *'\)[^']*'/\1$DB_PASS'/" config.php
  
  touch  /var/www/html/cacti/log/cacti.log

  cd /var/www/html/cacti/plugins
  git clone https://github.com/Cacti/plugin_weathermap weathermap
  chown -R www-data:www-data /var/www/html/cacti/plugins

  chown -R www-data:www-data /var/www/html

else
 echo "[Entrypoint] files in /var/www/html/ exists - skipping cacti installation"
fi

until mysql -h"$DB_ADDRESS" -u"$DB_USER" -p"$DB_PASS" -e "SELECT 1;" >/dev/null 2>&1; do
    echo "[Entrypoint] waiting for database..."
    sleep 2
done

echo "[Entrypoint] checking database existence of tables"
if [ "$(mariadb -h"$DB_ADDRESS" -u"$DB_USER" -p"$DB_PASS" -Ns \
    -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DB_NAME';")" -eq 0 ]; then
    echo "[Entrypoint] database is empty — installing..."

mariadb -u root -pmy-secret-pw -h cacti-mariadb <<EOF
CREATE DATABASE IF NOT EXISTS cacti DEFAULT CHARACTER SET utf8 COLLATE utf8_unicode_ci;
GRANT ALL PRIVILEGES ON cacti.* TO 'cacti'@'%' IDENTIFIED BY 'cacti';
GRANT SELECT ON mysql.time_zone_name TO 'cacti'@'%';
ALTER DATABASE cacti CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
ALTER USER 'cacti'@'%' IDENTIFIED BY '$DB_PASS';
FLUSH PRIVILEGES;
EOF

mariadb -u root -p$DB_ROOT_PASS -h $DB_ADDRESS cacti < /var/www/html/cacti/cacti.sql

else
    echo "[Entrypoint] database exists - skipping"
fi


(crontab -l 2>/dev/null; echo "*/5 * * * * php /var/www/html/cacti/poller.php &>/dev/null") | crontab -

grep -q '^memory_limit' /etc/php/8.2/apache2/php.ini \
  && sed -i 's/^memory_limit\s*=.*/memory_limit = 400M/' /etc/php/8.2/apache2/php.ini \
  || echo 'memory_limit = 400M' >> /etc/php/8.2/apache2/php.ini

grep -q '^max_execution_time' /etc/php/8.2/apache2/php.ini \
  && sed -i 's/^max_execution_time\s*=.*/max_execution_time = 60/' /etc/php/8.2/apache2/php.ini \
  || echo 'max_execution_time = 60' >> /etc/php/8.2/apache2/php.ini

echo "[Entrypoint] DONE"

service cron start

exec apachectl -D FOREGROUND


