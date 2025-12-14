$ErrorActionPreference = "Stop"

Write-Host "Tearing down Nextcloud stack" -ForegroundColor Cyan

# Attempt to get project name dynamically from docker compose
try {
    $projectName = (docker compose ls --format json | ConvertFrom-Json |
        Where-Object { $_.Name } |
        Select-Object -First 1).Name
} catch {
    $projectName = $null
}

# Fallback to folder name if docker compose ls fails or returns null
if (-not $projectName) {
    $projectName = (Split-Path -Leaf (Get-Location)).ToLower()
    Write-Host "Falling back to folder name as project name: $projectName" -ForegroundColor Gray
} else {
    # Docker sometimes returns uppercase names; normalize to lowercase
    $projectName = $projectName.ToLower()
    Write-Host "Detected Compose project name: $projectName" -ForegroundColor Gray
}

$volumeName = "${projectName}_html"
Write-Host "Target volume to remove: $volumeName" -ForegroundColor Yellow

# Bring the stack down (do NOT use -v)
docker compose down
if ($LASTEXITCODE -ne 0) {
    Write-Error "Compose down failed"
    exit 1
}

# Check if the volume exists
$volumeExists = docker volume ls --format "{{.Name}}" | Where-Object { $_ -eq $volumeName }

if ($volumeExists) {
    docker volume rm $volumeName
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to remove volume $volumeName"
        exit 1
    }
    Write-Host "Volume $volumeName removed successfully." -ForegroundColor Green
} else {
    Write-Host "Volume $volumeName does not exist, skipping removal." -ForegroundColor Gray
}

Write-Host "Nextcloud stack teardown complete." -ForegroundColor Green
