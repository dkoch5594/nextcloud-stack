param(
    [switch]$NoPull,
    [switch]$follow,
    [switch]$Debug
)

$ErrorActionPreference = "Stop"

# ---- Helper: generate cryptographically secure random strings ----
# source: https://github.com/nextcloud/server/blob/master/lib/private/Security/SecureRandom.php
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

# ---- Secret definitions ----
# system_secret CharSet taken from SecureRandom.php
# NextCloud Error: Only the following characters are allowed in an Login: "a-z", "A-Z", "0-9", spaces and "_.@-'"
# >> prevent non-printing characters at the end of secrets (\r, \n)
# MariaDB Error: You cannot use dots in the database name MySQL/MariaDB
$secretsToCreate = @(
    @{ Name = "nextcloud_mysql_root_password";  Length = 20; CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' },
    @{ Name = "nextcloud_mysql_user";           Length = 10;  CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' },
    @{ Name = "nextcloud_mysql_password";       Length = 20; CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' },
    @{ Name = "nextcloud_mysql_database";       Length = 10;  CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' },
    # ^^^ clear ^^^
    @{ Name = "nextcloud_admin_user";           Length = 10;  CharSet = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.@-' },
    # vvv clear vvv
    @{ Name = "nextcloud_admin_password";       Length = 20;  CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' },
    @{ Name = "nextcloud_system_secret";        Length = 48;  CharSet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' }
)

# ---- Create Docker secrets if they don't exist ----
$createdSecrets = @{}

foreach ($secret in $secretsToCreate) {
    $name = $secret.Name
    $existing = docker secret ls --format "{{.Name}}" | Where-Object { $_ -eq $name }

    if (-not $existing) {
        # Generate value in memory only with the appropriate character set
        $value = New-RandomString -Length $secret.Length -Characters $secret.CharSet

        # Create docker secret using ProcessStartInfo to avoid shell/newline issues
        # Powershell pipelines don't pass bytes, so docker can't read secret values from one
        # cmd /c echo ... fails due to input parsing reason?
        # so we're writing c# code instead 🤦
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "docker"
        $psi.Arguments = "secret create $name -"
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true

        $process = [System.Diagnostics.Process]::Start($psi)

        # Write the secret value exactly as-is (no newline)
        $process.StandardInput.Write($value)
        $process.StandardInput.Close()

        $process.WaitForExit()

        if ($process.ExitCode -ne 0) {
            $err = $process.StandardError.ReadToEnd()
            Write-Error "Failed to create secret $name. Docker error: $err"
            exit 1
        }

        $createdSecrets[$name] = $value
        Write-Host "Secret '$name' created in Swarm" -ForegroundColor Green
    } else {
        Write-Host "Secret '$name' already exists, skipping creation" -ForegroundColor Gray
    }
}

# ---- Debug output for secrets ----
if ($Debug -and $createdSecrets.Count -gt 0) {
    Write-Warning "DEBUG MODE: Printing secret values to console (do NOT use in production!)"
    foreach ($kvp in $createdSecrets.GetEnumerator()) {
        Write-Host "$($kvp.Key) = $($kvp.Value)"
    }
}

# ---- Pull images unless -NoPull is passed ----
$ComposeFile = "docker-compose.yml"
if (-not $NoPull) {
    Write-Host "Pulling/updating all unique images from registry..." -ForegroundColor Yellow

    $config = docker compose -f $ComposeFile config
    $images = ($config | Select-String -Pattern "image: " | ForEach-Object { $_.Line.Split(" ")[1] }) | Sort-Object -Unique

    foreach ($image in $images) {
        Write-Host "Pulling image: $image"
        docker pull $image
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to pull image $image"
            exit 1
        }
    }

    $resolveFlag = "always"
} else {
    Write-Host "Skipping image pull (-NoPull passed)" -ForegroundColor Yellow
    $resolveFlag = "never"
}

# ---- Deploy stack ----
$StackName = "nextcloud"
Write-Host "Deploying Nextcloud stack '$StackName'..." -ForegroundColor Cyan
docker stack deploy --compose-file $ComposeFile --resolve-image $resolveFlag --detach=true $StackName
if ($LASTEXITCODE -ne 0) {
    Write-Error "Stack deploy failed"
    exit 1
}

Write-Host "Nextcloud stack deployed successfully." -ForegroundColor Green

# ---- Follow app logs if requested ----
if ($follow) {
    Write-Host "Following app logs (Ctrl+C to stop)..." -ForegroundColor Cyan
    docker service logs $StackName"_app" -f
}
