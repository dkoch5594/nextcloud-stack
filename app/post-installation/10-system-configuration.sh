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

# set default phone region
echo Setting default phone region
php occ config:system:set default_phone_region --value US

# set overwrite.cli.url if the environment variable is valid
# this is only necessary in dev/test to help NC self tests complete
if [[ -n "${OVERWRITE_CLI_URL:-}" ]]
then
    echo Setting overwrite.cli.url
    php occ config:system:set overwrite.cli.url --value $OVERWRITE_CLI_URL
else
    echo No overwrite.cli.url found
fi

# Set a maintenance window for reasons
#  https://docs.nextcloud.com/server/32/admin_manual/configuration_server/background_jobs_configuration.html#parameters
# Currently set to 0230 IST == 2100 UTC
# TODO: find a way to change this without a code commit
echo Setting the maintenance window
if [[ -n "${MAINT_WIND_START_UTC:-}" ]]
then
    php occ config:system:set maintenance_window_start --type=integer --value=$MAINT_WIND_START_UTC
else
    # 0800 UTC is 0300 EST
    php occ config:system:set maintenance_window_start --type=integer --value=8
fi

# perform expensive repairs
#  https://docs.nextcloud.com/server/20/admin_manual/configuration_server/occ_command.html#maintenance-commands
# for example: mimetype migrations
echo Performing outstanding repairs
php occ maintenance:repair --include-expensive

# add missing indices
echo Adding missing indices
php occ db:add-missing-indices

