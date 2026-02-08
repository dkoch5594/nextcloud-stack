# Custom Nextcloud App Image

This Docker image extends the official `nextcloud:32.0.3-fpm-alpine` image to include:

- Custom PHP-FPM configuration
- Opcache configuration
- Post-installation hooks for configuring the system
- Automatic data directory permission fixing on startup

It is intended for use in a Docker Swarm stack deployment.

---

## Features

- Uses `www-data` as the runtime user.
- Supports the `NEXTCLOUD_DATA_DIR` environment variable for flexible data storage locations.
- Pre-applies recommended PHP-FPM and Opcache settings via Docker configs.
- Compatible with Swarm secrets for sensitive credentials (admin, database, system secret).
- Post-installation hooks for configuring Nextcloud after the container starts.

---

## Usage

### Build the image

```bash
docker build -t your-dockerhub-username/nextcloud-app:latest ./app
```

## Entrypoint Behavior

The container automatically fixes permissions on the Nextcloud data directory (/data by default, or $NEXTCLOUD_DATA_DIR if set).

```bash
chown -R www-data:www-data $NEXTCLOUD_DATA_DIR
chmod 770 $NEXTCLOUD_DATA_DIR
```

It then forwards any CMD arguments to the original Nextcloud entrypoint. If no arguments are provided, it starts php-fpm.

