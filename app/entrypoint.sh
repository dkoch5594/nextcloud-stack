#!/bin/sh
set -e

# Determine data directory
DATA_DIR=${NEXTCLOUD_DATA_DIR:-/data}

echo "Fixing permissions on $DATA_DIR..."
chown -R www-data:www-data "$DATA_DIR"
chmod 770 "$DATA_DIR"

# IMPORTANT:
# If no args were passed, forward the default CMD
if [ "$#" -eq 0 ]; then
  set -- php-fpm
fi

exec /entrypoint.sh "$@"
