<#
.SYNOPSIS
    Fast report of the largest files and immediate subdirectories without
    following symlinks, junctions, or reparse points.

.EXAMPLE
    .\big-files.ps1 -Path D:\
    .\big-files.ps1 -Path C:\Users\avadh -Top 15 -MinSizeMB 100
#>

[CmdletBinding()]
param(
    [string]$Path = '.',
    [int]$Top = 20,
    [double]$MinSizeMB = 50
)

$root = (Resolve-Path -LiteralPath $Path).Path
$minBytes = [int64]($MinSizeMB * 1MB)
$files = New-Object System.Collections.Generic.List[object]

$stack = New-Object System.Collections.Generic.Stack[string]
$stack.Push($root)
while ($stack.Count -gt 0) {
    $cur = $stack.Pop()
    try {
        $di = New-Object System.IO.DirectoryInfo($cur)
        foreach ($f in $di.EnumerateFiles()) {
            try {
                if ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($f.Length -ge $minBytes) {
                    $files.Add([pscustomobject]@{
                        SizeGB  = [math]::Round($f.Length / 1GB, 3)
                        SizeMB  = [math]::Round($f.Length / 1MB, 1)
                        LastMod = $f.LastWriteTime.ToString('yyyy-MM-dd')
                        Path    = $f.FullName
                    })
                }
            } catch {}
        }
        foreach ($d in $di.EnumerateDirectories()) {
            try {
                if ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                $stack.Push($d.FullName)
            } catch {}
        }
    } catch {}
}

Write-Host "Top $Top files >= $MinSizeMB MB under $root" -ForegroundColor White
$files | Sort-Object SizeMB -Descending | Select-Object -First $Top | Format-Table -AutoSize
