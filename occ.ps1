param (
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

# Fail fast on errors
$ErrorActionPreference = "Stop"

# Execute occ with all passed arguments
docker compose exec app php occ @Args
