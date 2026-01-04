#!/bin/sh
alias echo="echo [$(basename -s .sh $0)] "

# Applies config.php:secret value from docker secret
# Enables the default twofactor_totp app
# Enforces all users to use it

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
