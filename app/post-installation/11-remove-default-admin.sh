#!/bin/sh
alias echo="echo [$(basename -s .sh $0)] "

# Removes the NEXTCLOUD_ADMIN_USER defined in docker-compose.yml
# NextCloud attempts to create this user on every install, and fails if the user exists
# Since we're not using a persistent code directory, every run of the stack is an installation,
#  so this is a problem after the first run of the stack
#   - Login is invalid because files already exist for this user
#   - The Login is already being used
# Also, removing this user eliminates some issues with storing a password as a secret

echo Removing the default admin
php occ user:delete $NEXTCLOUD_ADMIN_USER