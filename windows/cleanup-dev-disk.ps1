<#
.SYNOPSIS
    Safe, repeatable Windows development disk cleanup script for C: and D:.

.DESCRIPTION
    Cleans regenerable dev caches, temporary crash dumps, safe project build
    outputs, and Docker build cache while strictly protecting SQL Server data,
    active Sprint 0 / Clever Sales sandboxes, OMR image bin folders, Docker
    volumes, active Flutter SDK, AI models, and IDE/agent state.

    By default, runs in DRY-RUN mode (no deletions) unless -Execute is passed.

.EXAMPLE
    # Preview what would be cleaned (safe dry run, no changes)
    .\cleanup-dev-disk.ps1

.EXAMPLE
    # Run low-risk caches + temp/dumps + Docker build cache
    .\cleanup-dev-disk.ps1 -Caches -Temp -DockerCache -Execute

.EXAMPLE
    # Run safe full cleanup (caches + build outputs + temp + Docker build cache)
    .\cleanup-dev-disk.ps1 -All -Execute

.EXAMPLE
    # Run safe full cleanup + Recycle Bin + compact Docker VHDX (run PowerShell as Admin)
    .\cleanup-dev-disk.ps1 -All -RecycleBin -CompactDocker -Execute
#>

[CmdletBinding()]
param(
    [switch]$All,
    [switch]$Caches,
    [switch]$BuildOutputs,
    [switch]$Temp,
    [switch]$RecycleBin,
    [switch]$DockerCache,
    [switch]$CompactDocker,
    [switch]$Execute,
    [string]$ProductsRoot = 'D:\company\products',
    [string]$DockerVhdx   = 'D:\DockerDesktop\DockerDesktopWSL\disk\docker_data.vhdx'
)

$ErrorActionPreference = 'Continue'

# If no category switches are specified, select the safe defaults.
if (-not ($All -or $Caches -or $BuildOutputs -or $Temp -or $RecycleBin -or $DockerCache -or $CompactDocker)) {
    $All = $true
}
if ($All) {
    $Caches       = $true
    $BuildOutputs = $true
    $Temp         = $true
    $DockerCache  = $true
}

$IsDryRun = -not $Execute
$IsAdmin  = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# Explicitly protected paths (NEVER deleted by this script)
$ExcludedProjectPaths = @(
    'D:\company\products\omr\api\tests\SchoolErp.IntegrationTests\bin',
    'D:\company\products\omr\api\tests\SchoolErp.UnitTests\bin',
    'D:\company\products\omr\api\bin',
    'D:\company\products\omr\api\OmrPlatform.Worker\bin',
    'D:\company\products\omr\desktop\OmrDesktopApp.Tests\bin',
    'D:\company\products\omr\desktop\OmrDesktopApp\bin',
    'D:\company\products\omr\api\publish',
    'D:\company\products\clever\clever-sales\.s207-isolated-cache'
)

function Get-DriveSnapshot {
    Get-Volume |
        Where-Object { $_.DriveLetter -in 'C','D' } |
        Sort-Object DriveLetter |
        ForEach-Object {
            [pscustomobject]@{
                Drive  = "$($_.DriveLetter):"
                FreeGB = [math]::Round($_.SizeRemaining / 1GB, 2)
                UsedGB = [math]::Round(($_.Size - $_.SizeRemaining) / 1GB, 2)
                SizeGB = [math]::Round($_.Size / 1GB, 2)
                Target = if ($_.DriveLetter -eq 'C') { 25 } else { 20 }
                Status = if (($_.DriveLetter -eq 'C' -and ($_.SizeRemaining / 1GB) -ge 25) -or
                             ($_.DriveLetter -eq 'D' -and ($_.SizeRemaining / 1GB) -ge 20)) { 'OK' } else { 'LOW' }
            }
        }
}

function Remove-SafeDirectory {
    param([string]$Path, [string]$Label)
    if (-not (Test-Path -LiteralPath $Path)) {
        return
    }
    if ($IsDryRun) {
        Write-Host "  [DRY-RUN] Would remove: $Path ($Label)" -ForegroundColor Yellow
        return
    }
    Write-Host "  [REMOVE]  $Path ($Label)" -ForegroundColor Cyan
    cmd /c rmdir /s /q "$Path" 2>$null
    if (Test-Path -LiteralPath $Path) {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $Path) {
        Write-Host "  [PARTIAL] Some files locked or still present: $Path" -ForegroundColor DarkYellow
    } else {
        Write-Host "  [OK]      Removed: $Path" -ForegroundColor Green
    }
}

Write-Host ''
Write-Host '============================================================' -ForegroundColor White
Write-Host " Windows Dev Disk Cleanup  |  Mode: $(if ($IsDryRun) { 'DRY-RUN (no deletions)' } else { 'EXECUTE' })" -ForegroundColor White
Write-Host " Admin: $IsAdmin" -ForegroundColor White
Write-Host '============================================================' -ForegroundColor White
Write-Host ''
Write-Host '--- BEFORE ---' -ForegroundColor White
$before = Get-DriveSnapshot
$before | Format-Table -AutoSize

# ------------------------------------------------------------------
# 1. Low-risk development caches (C:)
# ------------------------------------------------------------------
if ($Caches) {
    Write-Host '--- [1] Development Caches ---' -ForegroundColor White

    if ($IsDryRun) {
        Write-Host '  [DRY-RUN] Would run: npm cache clean --force' -ForegroundColor Yellow
        Write-Host '  [DRY-RUN] Would run: dotnet nuget locals http-cache --clear' -ForegroundColor Yellow
        Write-Host '  [DRY-RUN] Would run: pip cache purge' -ForegroundColor Yellow
    } else {
        if (Get-Command npm -ErrorAction SilentlyContinue) {
            Write-Host '  [RUN]     npm cache clean --force' -ForegroundColor Cyan
            npm cache clean --force 2>&1 | Out-Null
        }
        if (Get-Command dotnet -ErrorAction SilentlyContinue) {
            Write-Host '  [RUN]     dotnet nuget locals http-cache --clear' -ForegroundColor Cyan
            dotnet nuget locals http-cache --clear 2>&1 | Out-Null
        }
        if (Get-Command pip -ErrorAction SilentlyContinue) {
            Write-Host '  [RUN]     pip cache purge' -ForegroundColor Cyan
            pip cache purge 2>&1 | Out-Null
        }
    }

    $cacheDirs = @(
        @{ Path = "$env:USERPROFILE\.gradle\caches"; Label = 'Gradle caches' },
        @{ Path = "$env:LOCALAPPDATA\npm-cache";     Label = 'npm cache' },
        @{ Path = "$env:LOCALAPPDATA\Composer";      Label = 'Composer cache' },
        @{ Path = "$env:LOCALAPPDATA\Yarn";          Label = 'Yarn cache' },
        @{ Path = "$env:LOCALAPPDATA\pip\Cache";     Label = 'pip cache' },
        @{ Path = "$env:LOCALAPPDATA\Pub\Cache";     Label = 'Dart/Flutter Pub cache' }
    )
    foreach ($item in $cacheDirs) {
        Remove-SafeDirectory -Path $item.Path -Label $item.Label
    }
    Write-Host ''
}

# ------------------------------------------------------------------
# 2. Safe project build outputs & node_modules (D:)
# ------------------------------------------------------------------
if ($BuildOutputs) {
    Write-Host "--- [2] Project Build Outputs ($ProductsRoot) ---" -ForegroundColor White
    if (Test-Path -LiteralPath $ProductsRoot) {
        $targetNames = @('node_modules','bin','obj','dist','build','.dart_tool','.gradle','coverage')
        $matched = New-Object System.Collections.Generic.List[string]
        $stack = New-Object System.Collections.Generic.Stack[string]
        $stack.Push($ProductsRoot)

        while ($stack.Count -gt 0) {
            $cur = $stack.Pop()
            try {
                $di = New-Object System.IO.DirectoryInfo($cur)
                foreach ($sub in $di.EnumerateDirectories()) {
                    if ($sub.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                    if ($sub.Name -eq '.git') { continue }
                    if ($ExcludedProjectPaths -contains $sub.FullName) {
                        Write-Host "  [PROTECTED] Skipping: $($sub.FullName)" -ForegroundColor DarkGray
                        continue
                    }
                    if ($targetNames -contains $sub.Name) {
                        $matched.Add($sub.FullName)
                        continue
                    }
                    $stack.Push($sub.FullName)
                }
            } catch {}
        }

        Write-Host "  Found $($matched.Count) regenerable build/dependency directories." -ForegroundColor White
        if ($IsDryRun) {
            $matched | Select-Object -First 25 | ForEach-Object {
                Write-Host "  [DRY-RUN] Would remove: $_" -ForegroundColor Yellow
            }
            if ($matched.Count -gt 25) {
                Write-Host "  ... and $($matched.Count - 25) more." -ForegroundColor Yellow
            }
        } else {
            $removed = 0
            foreach ($p in $matched) {
                cmd /c rmdir /s /q "$p" 2>$null
                if (-not (Test-Path -LiteralPath $p)) {
                    $removed++
                } else {
                    Write-Host "  [PARTIAL] $p" -ForegroundColor DarkYellow
                }
            }
            Write-Host "  [OK]      Removed $removed / $($matched.Count) directories." -ForegroundColor Green
        }
    } else {
        Write-Host "  [SKIP]    Root not found: $ProductsRoot" -ForegroundColor DarkGray
    }
    Write-Host ''
}

# ------------------------------------------------------------------
# 3. Temporary files & crash dumps (never touches Temp\omr-*)
# ------------------------------------------------------------------
if ($Temp) {
    Write-Host '--- [3] Temp Files & Crash Dumps ---' -ForegroundColor White
    $tempDirs = @(
        @{ Path = "$env:LOCALAPPDATA\Temp\wsl-crashes";          Label = 'WSL crash dumps' },
        @{ Path = "$env:LOCALAPPDATA\Temp\DiagOutputDir";        Label = 'Diagnostics output' },
        @{ Path = "$env:LOCALAPPDATA\Temp\Diagnostics";          Label = 'Diagnostics logs' },
        @{ Path = "$env:LOCALAPPDATA\Temp\vscode-stable-user-x64"; Label = 'VS Code temp updater' },
        @{ Path = "$env:LOCALAPPDATA\Temp\DockerDesktopUpdates"; Label = 'Docker Desktop temp updater' },
        @{ Path = "$env:LOCALAPPDATA\CrashDumps";                Label = 'Windows app crash dumps' }
    )
    foreach ($item in $tempDirs) {
        Remove-SafeDirectory -Path $item.Path -Label $item.Label
    }
    Write-Host ''
}

# ------------------------------------------------------------------
# 4. Recycle Bin (opt-in only)
# ------------------------------------------------------------------
if ($RecycleBin) {
    Write-Host '--- [4] Recycle Bin (C: & D:) ---' -ForegroundColor White
    if ($IsDryRun) {
        Write-Host '  [DRY-RUN] Would clear Recycle Bin on C: and D:' -ForegroundColor Yellow
    } else {
        Clear-RecycleBin -DriveLetter C,D -Force -ErrorAction SilentlyContinue
        Write-Host '  [OK]      Recycle Bin cleared on C: and D:' -ForegroundColor Green
    }
    Write-Host ''
}

# ------------------------------------------------------------------
# 5. Docker build cache (NEVER deletes volumes or containers)
# ------------------------------------------------------------------
if ($DockerCache) {
    Write-Host '--- [5] Docker Build Cache ---' -ForegroundColor White
    if (Get-Command docker -ErrorAction SilentlyContinue) {
        docker info --format '{{.ServerVersion}}' 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) {
            if ($IsDryRun) {
                Write-Host '  [DRY-RUN] Would run: docker builder prune -af' -ForegroundColor Yellow
                docker system df
            } else {
                Write-Host '  [RUN]     docker builder prune -af' -ForegroundColor Cyan
                docker builder prune -af | Select-Object -Last 5
                docker system df
            }
        } else {
            Write-Host '  [SKIP]    Docker engine is not running.' -ForegroundColor DarkGray
        }
    } else {
        Write-Host '  [SKIP]    docker CLI not found.' -ForegroundColor DarkGray
    }
    Write-Host ''
}

# ------------------------------------------------------------------
# 6. Docker VHDX compaction (Admin required, stops WSL2)
# ------------------------------------------------------------------
if ($CompactDocker) {
    Write-Host '--- [6] Docker VHDX Compaction ---' -ForegroundColor White
    if (-not (Test-Path -LiteralPath $DockerVhdx)) {
        Write-Host "  [SKIP]    VHDX not found: $DockerVhdx" -ForegroundColor DarkGray
    } elseif ($IsDryRun) {
        $sz = [math]::Round((Get-Item -LiteralPath $DockerVhdx).Length / 1GB, 2)
        Write-Host "  [DRY-RUN] Would stop WSL2 and compact $DockerVhdx (current: $sz GB) [requires Admin]" -ForegroundColor Yellow
    } elseif (-not $IsAdmin) {
        Write-Host '  [SKIP]    Administrator privileges required for diskpart compact vdisk.' -ForegroundColor DarkYellow
        Write-Host '            Quit Docker Desktop and re-run this script in an elevated PowerShell with -CompactDocker -Execute.' -ForegroundColor DarkYellow
    } else {
        $beforeVhdx = [math]::Round((Get-Item -LiteralPath $DockerVhdx).Length / 1GB, 2)
        Write-Host '  [RUN]     Shutting down WSL2 (ensure Docker Desktop is closed)...' -ForegroundColor Cyan
        wsl --shutdown
        Start-Sleep -Seconds 3
        $dpScript = @"
select vdisk file="$DockerVhdx"
attach vdisk readonly
compact vdisk
detach vdisk
exit
"@
        $dpScript | diskpart
        $afterVhdx = [math]::Round((Get-Item -LiteralPath $DockerVhdx).Length / 1GB, 2)
        Write-Host "  [OK]      VHDX size: $beforeVhdx GB -> $afterVhdx GB" -ForegroundColor Green
    }
    Write-Host ''
}

Write-Host '--- AFTER ---' -ForegroundColor White
$after = Get-DriveSnapshot
$after | Format-Table -AutoSize

if ($IsDryRun) {
    Write-Host 'NOTE: Dry-run complete. Re-run with -Execute to apply changes.' -ForegroundColor Yellow
    Write-Host ''
}
