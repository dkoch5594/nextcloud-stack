#!/bin/sh
set -e

echo "Fixing permissions on /data..."
chown -R www-data:www-data /data
chmod 770 /data

# IMPORTANT:
# If no args were passed, forward the default CMD
if [ "$#" -eq 0 ]; then
  set -- php-fpm
fi

exec /entrypoint.sh "$@"
