#!/bin/sh
set -eu

# every 2 minutes
echo "*/2 * * * * php -f /var/www/html/cron.php" | crontab -u www-data -

crond -b -l 8

echo "Cron service started (running every 2 minutes)..."

exec /entrypoint.sh "$@"
