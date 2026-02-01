param(
    [switch]$NoPull,
    [switch]$Follow
)

$ErrorActionPreference = "Stop"

$StackName   = "nextcloud"
$ComposeFile = "docker-compose.yml"
$SecretName  = "system_secret"

Write-Host "Deploying Nextcloud stack (Swarm mode)" -ForegroundColor Cyan
Write-Host "Stack name: $StackName" -ForegroundColor Gray

# ------------------------------------------------------------
# Ensure managed Docker secret exists
# ------------------------------------------------------------

$secretExists = docker secret ls --format "{{.Name}}" |
    Where-Object { $_ -eq $SecretName }

if (-not $secretExists) {
    Write-Host "Creating Docker secret '$SecretName'" -ForegroundColor Yellow

    function New-RandomString {
        param(
            [int]$Length,
            [string]$Characters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
        )

        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        $bytes = New-Object byte[] 4
        $sb = New-Object System.Text.StringBuilder

        for ($i = 0; $i -lt $Length; $i++) {
            $rng.GetBytes($bytes)
            $index = [BitConverter]::ToUInt32($bytes, 0) % $Characters.Length
            [void]$sb.Append($Characters[$index])
        }

        $rng.Dispose()
        return $sb.ToString()
    }

    $secretValue = New-RandomString -Length 48
    $secretValue | docker secret create $SecretName -

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to create Docker secret '$SecretName'"
        exit 1
    }

    Write-Host "Secret '$SecretName' created." -ForegroundColor Green
}
else {
    Write-Host "Secret '$SecretName' already exists." -ForegroundColor Gray
}

# ------------------------------------------------------------
# Pull images (re-pull unless -NoPull)
# ------------------------------------------------------------

if (-not $NoPull) {
    # Pull/update all unique images used in the Compose stack
    Write-Host "Pulling/updating all unique images from registry..." -ForegroundColor Yellow

    try {
        $configJson = docker compose -f $ComposeFile config --format json | ConvertFrom-Json
    } catch {
        Write-Error "Failed to parse docker compose config as JSON. Ensure your Docker Compose is v2.17+."
        exit 1
    }

    $images = $configJson.services | ForEach-Object { $_.Value.image } | Sort-Object -Unique

    foreach ($img in $images) {
        Write-Host "Pulling $img..." -ForegroundColor Gray
        docker pull $img
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to pull image: $img"
            exit 1
        }
    }

} else {
    Write-Host "-NoPull passed → using local images (missing images will be pulled automatically by stack deploy)" -ForegroundColor Cyan
}

# ------------------------------------------------------------
# Deploy stack
# ------------------------------------------------------------

# Determine image resolution behavior
$imageResolution = if ($NoPull) { "never" } else { "always" }

Write-Host "Deploying stack '$StackName' with image resolution: $imageResolution" -ForegroundColor Cyan

docker stack deploy `
    --compose-file $ComposeFile `
    --resolve-image $imageResolution `
    --detach=true `
    $StackName

if ($LASTEXITCODE -ne 0) {
    Write-Error "Stack deployment failed"
    exit 1
}

Write-Host "Nextcloud stack deployed successfully." -ForegroundColor Green

# ------------------------------------------------------------
# Optional log follow
# ------------------------------------------------------------

if ($Follow) {
    Write-Host "Following app service logs (Ctrl+C to stop)..." -ForegroundColor Cyan
    docker service logs "${StackName}_app" -f
}
