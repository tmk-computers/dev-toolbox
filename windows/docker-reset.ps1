<#
.SYNOPSIS
    Inspect Docker containers, volumes, and dangling images; optionally prune
    ONLY dangling images and stopped containers (NEVER touches named volumes).

.EXAMPLE
    .\docker-reset.ps1
    .\docker-reset.ps1 -PruneDangling -Execute
    .\docker-reset.ps1 -StopAll -Execute
#>

[CmdletBinding()]
param(
    [switch]$StopAll,
    [switch]$PruneDangling,
    [switch]$Execute
)

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host 'docker CLI not found.' -ForegroundColor Red
    exit 1
}
docker info --format '{{.ServerVersion}}' 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Docker engine is not running.' -ForegroundColor Yellow
    exit 1
}

$IsDryRun = -not $Execute
Write-Host "=== DOCKER RESET  |  Mode: $(if ($IsDryRun) { 'DRY-RUN' } else { 'EXECUTE' }) ===" -ForegroundColor White
docker system df

Write-Host "`n--- CONTAINERS ---" -ForegroundColor White
docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'

Write-Host "`n--- NAMED VOLUMES (ALWAYS PROTECTED) ---" -ForegroundColor White
docker volume ls --format '{{.Name}}' | Where-Object { $_ -notmatch '^[0-9a-f]{64}$' } | ForEach-Object {
    Write-Host "  [PROTECTED] $_" -ForegroundColor DarkGray
}

if ($StopAll) {
    $running = docker ps -q
    if ($running) {
        if ($IsDryRun) {
            Write-Host "`n[DRY-RUN] Would stop $($running.Count) running container(s)." -ForegroundColor Yellow
        } else {
            Write-Host "`n[RUN] Stopping running containers..." -ForegroundColor Cyan
            docker stop $running
        }
    } else {
        Write-Host "`nNo running containers to stop." -ForegroundColor Green
    }
}

if ($PruneDangling) {
    if ($IsDryRun) {
        Write-Host "`n[DRY-RUN] Would run: docker image prune -f (dangling images only; volumes untouched)" -ForegroundColor Yellow
    } else {
        Write-Host "`n[RUN] Pruning dangling images..." -ForegroundColor Cyan
        docker image prune -f
        docker system df
    }
}

if ($IsDryRun) {
    Write-Host "`nNOTE: Dry-run only. Pass -Execute with -StopAll and/or -PruneDangling to apply." -ForegroundColor Yellow
}
