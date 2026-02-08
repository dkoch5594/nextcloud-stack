param (
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Args
)

# Fail fast on errors
$ErrorActionPreference = "Stop"

$StackName   = "nextcloud"
$ServiceName = "${StackName}_app"

# ---- Find a running task for the app service ----
$taskId = docker service ps `
    --filter "desired-state=running" `
    --format "{{.ID}}" `
    $ServiceName |
    Select-Object -First 1

if (-not $taskId) {
    Write-Error "No running tasks found for service '$ServiceName'"
    exit 1
}

# ---- Resolve task → container ID ----
$containerId = docker inspect `
    --format "{{.Status.ContainerStatus.ContainerID}}" `
    $taskId

if (-not $containerId) {
    Write-Error "Failed to resolve container ID for task '$taskId'"
    exit 1
}

Write-Host "Running occ in container $containerId" -ForegroundColor Cyan

# ---- Execute occ ----
docker exec -it $containerId php occ @Args
