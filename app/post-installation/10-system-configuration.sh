#!/bin/sh
alias echo="echo [$(basename -s .sh $0)] "

# config.php has a system secret which is used for various purposes
#  https://docs.nextcloud.com/server/32/admin_manual/configuration_server/config_sample_php_parameters.html#secret
# most important for us, it use used by twofactor_* apps as a crypto primitive
# this is regenerated every time we install
# which means we lose our twofactor keys every time the stack goes down
# so manage it via docker secrets instead
# stack-up.* should create this if it doesn't exist
echo Applying system secret
# by default, occ will echo the key:value set, which exposes the secret,
#  so redirect everything to /dev/null...
php occ config:system:set secret --value=$(cat /run/secrets/system_secret) &> /dev/null
# and do our own confirmation
echo Successfully applied system secret

# Set a maintenance window for reasons
#  https://docs.nextcloud.com/server/32/admin_manual/configuration_server/background_jobs_configuration.html#parameters
# Currently set to 0230 IST == 2100 UTC
# TODO: find a way to change this without a code commit
echo Setting the maintenance window
php occ config:system:set maintenance_window_start --type=integer --value=21
