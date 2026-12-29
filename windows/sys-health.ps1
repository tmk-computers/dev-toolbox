<#
.SYNOPSIS
    Quick health snapshot of disk, memory, Docker, WSL, and common dev runtimes.

.EXAMPLE
    .\sys-health.ps1
#>

[CmdletBinding()]
param()

Write-Host '=== DISKS ===' -ForegroundColor White
Get-Volume |
    Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' } |
    Sort-Object DriveLetter |
    Select-Object DriveLetter,
        @{N='SizeGB';E={[math]::Round($_.Size/1GB,2)}},
        @{N='FreeGB';E={[math]::Round($_.SizeRemaining/1GB,2)}},
        @{N='UsedPct';E={[math]::Round((($_.Size - $_.SizeRemaining)/$_.Size)*100,1)}} |
    Format-Table -AutoSize

Write-Host '=== MEMORY ===' -ForegroundColor White
$os = Get-CimInstance Win32_OperatingSystem
$totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$freeGB  = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
$usedGB  = [math]::Round($totalGB - $freeGB, 2)
Write-Host "Used: $usedGB GB / $totalGB GB  (Free: $freeGB GB)"

Write-Host ''
Write-Host '=== DEV RUNTIMES ===' -ForegroundColor White
$tools = @(
    @{ Name = 'git';     Args = '--version' },
    @{ Name = 'node';    Args = '--version' },
    @{ Name = 'npm';     Args = '--version' },
    @{ Name = 'dotnet';  Args = '--version' },
    @{ Name = 'python';  Args = '--version' },
    @{ Name = 'flutter'; Args = '--version' },
    @{ Name = 'docker';  Args = '--version' }
)
foreach ($t in $tools) {
    if (Get-Command $t.Name -ErrorAction SilentlyContinue) {
        $ver = (& $t.Name $t.Args 2>&1 | Select-Object -First 1)
        Write-Host ("  {0,-10} {1}" -f $t.Name, $ver) -ForegroundColor Green
    } else {
        Write-Host ("  {0,-10} (not found)" -f $t.Name) -ForegroundColor DarkGray
    }
}

Write-Host ''
Write-Host '=== DOCKER ===' -ForegroundColor White
if (Get-Command docker -ErrorAction SilentlyContinue) {
    docker info --format '{{.ServerVersion}}' 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        docker system df
    } else {
        Write-Host '  Docker engine is not running.' -ForegroundColor DarkGray
    }
} else {
    Write-Host '  docker CLI not found.' -ForegroundColor DarkGray
}
