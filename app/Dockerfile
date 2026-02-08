# Base image
FROM nextcloud:32.0.3-fpm-alpine

# ---- OCI image metadata ----
LABEL org.opencontainers.image.title="Nextcloud FPM (custom)"
LABEL org.opencontainers.image.description="Nextcloud FPM image for Swarm deployment. Custom entrypoint, hooks, and PHP tuning."
LABEL org.opencontainers.image.version="32.0.3"
LABEL org.opencontainers.image.authors="dmkoch3 <dmkoch3@gmail.com>"
LABEL org.opencontainers.image.source="https://github.com/dkoch5594/nextcloud-stack"
LABEL org.opencontainers.image.licenses="AGPL-3.0"

# ---- Switch to root for image setup ----
USER root

# ---- Copy custom entrypoint and hooks ----
COPY entrypoint.sh /custom-entrypoint.sh
COPY post-installation/ /docker-entrypoint-hooks.d/post-installation/

# ---- Permissions ----
RUN chmod 755 /custom-entrypoint.sh \
 && chmod -R 755 /docker-entrypoint-hooks.d

# ---- PHP-FPM & OPCache config baked in ----
COPY php-fpm.conf /usr/local/etc/php-fpm.d/nextcloud.conf
COPY opcache.ini  /usr/local/etc/php/conf.d/opcache.ini

# ---- Runtime volumes (declared for clarity) ----
VOLUME ["/var/www/html", "/data"]

# ---- Runtime environment defaults ----
ENV NEXTCLOUD_DATAFOLDER=/data

# ---- Drop privileges back to www-data ----
USER www-data

# ---- Entrypoint and command ----
ENTRYPOINT ["/custom-entrypoint.sh"]
CMD ["php-fpm"]
