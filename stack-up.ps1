$ErrorActionPreference = "Stop"

Write-Host "Deploying Nextcloud stack" -ForegroundColor Cyan

# Pull fresh images (defined in your compose.yaml)
docker compose pull
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed pulling remote images"
    exit 1
}

# Bring the stack up
docker compose up -d
if ($LASTEXITCODE -ne 0) {
    Write-Error "Compose up failed"
    exit 1
}

Write-Host "Nextcloud stack deployed successfully." -ForegroundColor Green
