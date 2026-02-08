# Use the official Nextcloud FPM Alpine base image
FROM nextcloud:32.0.3-fpm-alpine

# ---- Copy custom entrypoint ----
COPY entrypoint.sh /custom-entrypoint.sh

# Ensure it is executable
RUN chmod +x /custom-entrypoint.sh

# ---- Copy post-installation hooks ----
COPY post-installation/ /docker-entrypoint-hooks.d/post-installation/

# Ensure hook scripts are executable
RUN find /docker-entrypoint-hooks.d/post-installation -type f -exec chmod +x {} \;

# ---- Drop privileges ----
# Nextcloud and PHP-FPM run as www-data
USER www-data

# ---- Runtime configuration ----
ENTRYPOINT ["/custom-entrypoint.sh"]
CMD ["php-fpm"]
