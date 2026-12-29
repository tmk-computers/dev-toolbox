<#
.SYNOPSIS
    Validate a .env file against .env.example WITHOUT printing any secret values.

.EXAMPLE
    .\env-doctor.ps1
    .\env-doctor.ps1 -EnvFile .env.local -ExampleFile .env.example
#>

[CmdletBinding()]
param(
    [string]$EnvFile     = '.env',
    [string]$ExampleFile = '.env.example'
)

function Get-EnvKeys {
    param([string]$Path)
    $map = @{}
    foreach ($line in Get-Content -LiteralPath $Path -ErrorAction Stop) {
        $trimmed = $line.Trim()
        if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
        if ($trimmed -match '^([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$') {
            $key = $matches[1]
            $val = $matches[2].Trim()
            $map[$key] = ($val.Length -gt 0)
        }
    }
    return $map
}

if (-not (Test-Path -LiteralPath $ExampleFile)) {
    Write-Host "Example file not found: $ExampleFile" -ForegroundColor Red
    exit 1
}
if (-not (Test-Path -LiteralPath $EnvFile)) {
    Write-Host "Target env file not found: $EnvFile" -ForegroundColor Red
    exit 1
}

$expected = Get-EnvKeys -Path $ExampleFile
$actual   = Get-EnvKeys -Path $EnvFile

$missing = $expected.Keys | Where-Object { -not $actual.ContainsKey($_) } | Sort-Object
$empty   = $expected.Keys | Where-Object { $actual.ContainsKey($_) -and -not $actual[$_] } | Sort-Object
$extra   = $actual.Keys   | Where-Object { -not $expected.ContainsKey($_) } | Sort-Object

Write-Host "Comparing $EnvFile against $ExampleFile (values hidden)" -ForegroundColor White
Write-Host ("  Expected keys : {0}" -f $expected.Count)
Write-Host ("  Present keys  : {0}" -f $actual.Count)

$exitCode = 0
if ($missing) {
    Write-Host "`n[MISSING] Required keys not in $EnvFile`:" -ForegroundColor Red
    $missing | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    $exitCode = 1
}
if ($empty) {
    Write-Host "`n[EMPTY] Keys present with empty value:" -ForegroundColor Yellow
    $empty | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
}
if ($extra) {
    Write-Host "`n[EXTRA] Keys in $EnvFile not listed in $ExampleFile`:" -ForegroundColor Cyan
    $extra | ForEach-Object { Write-Host "  - $_" -ForegroundColor Cyan }
}
if (-not $missing -and -not $empty) {
    Write-Host "`n[OK] All expected keys are present and non-empty." -ForegroundColor Green
}

exit $exitCode
