param(
    [switch]$NoPull
)

$ErrorActionPreference = "Stop"

# source: https://github.com/nextcloud/server/blob/master/lib/private/Security/SecureRandom.php
# used to create the config.php:secret
function New-RandomString {
    param(
        [Parameter(Mandatory)]
        [int]$Length,

        [string]$Characters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    )

    if ($Length -le 0) {
        throw [System.ArgumentOutOfRangeException]::new(
            "Length",
            "Invalid length specified: $Length must be bigger than 0"
        )
    }

    $maxCharIndex = $Characters.Length - 1
    $randomString = New-Object System.Text.StringBuilder

    # Use cryptographically secure RNG (equivalent to PHP random_int)
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $buffer = New-Object byte[] 4

    while ($Length -gt 0) {
        $rng.GetBytes($buffer)
        $randomNumber = [BitConverter]::ToUInt32($buffer, 0) % ($maxCharIndex + 1)
        [void]$randomString.Append($Characters[$randomNumber])
        $Length--
    }

    $rng.Dispose()
    return $randomString.ToString()
}

# config.php:secret must be static across stack runs
# if the docker secret source does not exist, create it,
#  then generate 48 random characters using New-RandomString above,
#  and save it in the file
# the enable-twofactor post-installation hook scrip will apply this value
#  as config.php:secret before doing any other configuration
$secretPath = ".\secrets\system_secret.txt"

# Ensure secrets directory exists
$secretsDir = Split-Path $secretPath -Parent
if (-not (Test-Path $secretsDir)) {
    New-Item -ItemType Directory -Path $secretsDir | Out-Null
}

# Create secret only if it does not exist
if (-not (Test-Path $secretPath)) {
    $secret = New-RandomString -Length 48
    Set-Content -Path $secretPath -Value $secret -NoNewline
    Write-Host "System secret created" -ForegroundColor Green
} else {
    Write-Host "System secret already exists" -ForegroundColor Gray
}

Write-Host "Deploying Nextcloud stack" -ForegroundColor Cyan

# Pull the Nextcloud image only if -NoPull is not passed
if (-not $NoPull) {
    Write-Host "Pulling images..." -ForegroundColor Yellow
    docker compose pull
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to pull images"
        exit 1
    }
} else {
    Write-Host "Skipping image pull" -ForegroundColor Yellow
}

# Bring the stack up
docker compose up -d
if ($LASTEXITCODE -ne 0) {
    Write-Error "Compose up failed"
    exit 1
}

Write-Host "Nextcloud stack deployed successfully." -ForegroundColor Green
