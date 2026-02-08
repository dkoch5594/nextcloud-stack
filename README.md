# Nextcloud Swarm Stack

This repository contains a **Docker Swarm stack** for Nextcloud, including:

- **Nextcloud app** (custom FPM container with optimized PHP/Opcache configs)
- **MariaDB** database
- **Redis** caching
- **NGINX** web server
- **Cron** service for background tasks
- Secure handling of credentials using **Docker secrets**
- Configurable **Docker configs** for PHP and NGINX

---

## Table of Contents

1. [Features](#features)  
2. [Prerequisites](#prerequisites)  
3. [Getting Started](#getting-started)  
4. [Deployment](#deployment)  
5. [Secrets Management](#secrets-management)  
6. [Service Configuration](#service-configuration)  
7. [Running OCC Commands](#running-occ-commands)  
8. [Development](#development)  
9. [Notes](#notes)  
10. [License](#license)  

---

## Features

- Multi-service stack ready for Docker Swarm
- Uses Docker secrets for sensitive information (admin user/password, DB credentials, system secret)
- Configurable via environment files and Docker configs
- Post-installation hooks baked into the custom app container
- Separate `cron` service for background Nextcloud jobs
- Optimized PHP-FPM and Opcache settings
- NGINX front-end for HTTP traffic

---

## Prerequisites

- Docker >= 23.0  
- Docker Compose >= 2.16  
- Docker Swarm initialized (`docker swarm init`)  
- Basic knowledge of Docker secrets and configs

---

## Getting Started

```powershell
git clone https://github.com/dkoch5594/nextcloud-stack.git
cd nextcloud-stack
```

## Deployment
Using stack-up.ps1 (Windows/PowerShell)

```
# Deploy the stack
.\stack-up.ps1
```

Options:
- NoPull → skip pulling new images from the registry
- Follow → stream logs from the app service

## Teardown
Use stack-down.ps1. This script will also remove the `html` volume, resulting in new code being installed every time the stack is deployed.

## Secrets Management
stack-up.ps1 will create all secrets needed for a zero-config deployment automatically (listed below). The admin user used to install Nextcloud will be deleted before the fpm-php server is started. Add a permanent administrator using occ, if desired.

Zero-config mandatory secrets:
- nextcloud_admin_user
- nextcloud_admin_password
- nextcloud_mysql_user
- nextcloud_mysql_password
- nextcloud_mysql_database
- nextcloud_system_secret

## Running OCC Commands

Use occ.ps1 to run Nextcloud commands on the app container:

```powershell
.\occ.ps1 maintenance:mode --on
.\occ.ps1 user:add newuser
```
