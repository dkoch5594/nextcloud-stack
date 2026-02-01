$ErrorActionPreference = "Stop"

$StackName   = "nextcloud"
$VolumeName  = "nextcloud_html"   # must match docker-compose.yml
$TimeoutSec  = 30

Write-Host "Tearing down Nextcloud stack (Swarm mode)" -ForegroundColor Cyan
Write-Host "Target stack: $StackName" -ForegroundColor Gray
Write-Host "Target volume: $VolumeName" -ForegroundColor Gray

# ---- Remove stack ----

docker stack rm $StackName
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to remove stack '$StackName'"
    exit 1
}

Write-Host "Stack removal initiated. Waiting for containers to release volume '$VolumeName'..." -ForegroundColor Yellow

# ---- Wait for volume to be released ----

$startTime = Get-Date
$volumeReleased = $false

while ((Get-Date) - $startTime -lt [TimeSpan]::FromSeconds($TimeoutSec)) {

    $containersUsingVolume = @()

    foreach ($id in (docker ps -a --format "{{.ID}}")) {

        # Inspect container safely (it may disappear mid-loop)
        $mounts = docker inspect $id --format '{{json .Mounts}}' 2>$null

        if ($LASTEXITCODE -ne 0 -or -not $mounts) {
            continue
        }

        if ($mounts -match '"Name":"' + [regex]::Escape($VolumeName) + '"') {
            $containersUsingVolume += $id
        }
    }

    if ($containersUsingVolume.Count -eq 0) {
        $volumeReleased = $true
        break
    }
    $elapsed  = (Get-Date) - $startTime
    $timeLeft = [Math]::Max(0, $TimeoutSec - [int]$elapsed.TotalSeconds)

    Write-Host "Waiting $timeLeft seconds for $($containersUsingVolume.Count) container(s) to release volume..." -ForegroundColor Gray
    Start-Sleep -Seconds 1
}

# ---- Remove volume ----

if (-not $volumeReleased) {
    Write-Error "Volume '$VolumeName' is still in use after $TimeoutSec seconds"
    exit 1
}

$volumeExists = docker volume ls --format "{{.Name}}" |
    Where-Object { $_ -eq $VolumeName }

if ($volumeExists) {
    Write-Host "Removing volume: $VolumeName" -ForegroundColor Yellow
    docker volume rm $VolumeName
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to remove volume '$VolumeName'"
        exit 1
    }
    Write-Host "Volume '$VolumeName' removed successfully." -ForegroundColor Green
}
else {
    Write-Host "Volume '$VolumeName' does not exist, skipping removal." -ForegroundColor Gray
}

Write-Host "Nextcloud stack teardown complete." -ForegroundColor Green
