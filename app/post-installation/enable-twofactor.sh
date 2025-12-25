#!/bin/sh

# Applies config.php:secret value from docker secret
# Enables the default twofactor_totp app
# Enforces all users to use it
alias echo="echo [$(basename -s .sh $0)] "

# twofactor_* apps use system secret
# this is regenerated every time we install
# so manage it via docker secrets instead
# stack-up.* should create this if it doesn't exist
echo Applying system secret
# by default, occ will echo the key:value set, which exposes the secret,
#  so redirect everything to /dev/null...
php occ config:system:set secret --value=$(cat /run/secrets/system_secret) &> /dev/null
# and do our own confirmation
echo Successfully applied system secret

echo Enabling twofactor_totp
php occ app:enable twofactor_totp

echo Enforcing twofactor for all users
# 'twofactor_enforced' => 'true',
# note that this is a string not a boolean
php occ config:system:set twofactor_enforced --value="true"

#'twofactor_enforced_groups' => 
#array (
#),
php occ config:system:set twofactor_enforced_groups --type json --value "[]"

#'twofactor_enforced_excluded_groups' => 
#array (
#),
php occ config:system:set twofactor_enforced_excluded_groups --type json --value "[]"
