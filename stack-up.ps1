$ErrorActionPreference = "Stop"

Write-Host "Deploying Nextcloud stack" -ForegroundColor Cyan

# Pull the Nextcloud image (defined in your compose.yaml)
docker compose pull app
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to pull Nextcloud image"
    exit 1
}

# Bring the stack up
docker compose up -d
if ($LASTEXITCODE -ne 0) {
    Write-Error "Compose up failed"
    exit 1
}

Write-Host "Nextcloud stack deployed successfully." -ForegroundColor Green
