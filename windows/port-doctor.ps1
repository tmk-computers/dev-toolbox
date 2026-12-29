<#
.SYNOPSIS
    Find which process is listening on a TCP port and optionally stop it.

.EXAMPLE
    .\port-doctor.ps1 -Port 3000
    .\port-doctor.ps1 -Port 5000 -Kill
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateRange(1, 65535)]
    [int]$Port,
    [switch]$Kill
)

$conns = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $conns) {
    Write-Host "No process is listening on port $Port." -ForegroundColor Green
    exit 0
}

$pids = $conns | Select-Object -ExpandProperty OwningProcess -Unique
foreach ($procId in $pids) {
    $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
    if ($proc) {
        Write-Host ("Port {0} -> PID {1} ({2})" -f $Port, $proc.Id, $proc.ProcessName) -ForegroundColor Cyan
        if ($Kill) {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            Write-Host "  Stopped PID $($proc.Id)." -ForegroundColor Yellow
        }
    } else {
        Write-Host ("Port {0} -> PID {1} (process info unavailable)" -f $Port, $procId) -ForegroundColor DarkYellow
    }
}

if (-not $Kill) {
    Write-Host "Tip: Re-run with -Kill to terminate." -ForegroundColor DarkGray
}
