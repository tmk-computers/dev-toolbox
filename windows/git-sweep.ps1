<#
.SYNOPSIS
    Scan a workspace for Git repos with uncommitted changes, unpushed commits,
    or stale local branches (strictly read-only).

.EXAMPLE
    .\git-sweep.ps1 -Root D:\company\products
    .\git-sweep.ps1 -Root . -StaleDays 30
#>

[CmdletBinding()]
param(
    [string]$Root = '.',
    [int]$StaleDays = 30
)

$repos = New-Object System.Collections.Generic.List[string]
$stack = New-Object System.Collections.Generic.Stack[string]
$stack.Push((Resolve-Path -LiteralPath $Root).Path)

while ($stack.Count -gt 0) {
    $cur = $stack.Pop()
    try {
        $di = New-Object System.IO.DirectoryInfo($cur)
        foreach ($sub in $di.EnumerateDirectories()) {
            if ($sub.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($sub.Name -in 'node_modules','bin','obj','build','dist','.dart_tool','.gradle') { continue }
            if ($sub.Name -eq '.git') {
                $repos.Add($cur)
                continue
            }
            $stack.Push($sub.FullName)
        }
    } catch {}
}

$cutoff = (Get-Date).AddDays(-$StaleDays)
$rows = foreach ($repo in ($repos | Sort-Object -Unique)) {
    $branch = (git -C $repo rev-parse --abbrev-ref HEAD 2>$null)
    $dirty  = ((git -C $repo status --porcelain 2>$null) | Measure-Object).Count
    $ahead  = (git -C $repo rev-list --count '@{u}..HEAD' 2>$null)
    if (-not $ahead) { $ahead = 'n/a' }

    $staleCount = 0
    $branches = git -C $repo for-each-ref --format='%(refname:short)|%(committerdate:iso8601)' refs/heads/ 2>$null
    foreach ($b in $branches) {
        $parts = $b -split '\|', 2
        if ($parts.Count -eq 2 -and $parts[0] -notin 'main','master','develop') {
            $dt = [datetime]::MinValue
            if ([datetime]::TryParse($parts[1], [ref]$dt) -and $dt -lt $cutoff) {
                $staleCount++
            }
        }
    }

    [pscustomobject]@{
        Repo          = $repo
        Branch        = $branch
        DirtyFiles    = $dirty
        Unpushed      = $ahead
        StaleBranches = $staleCount
    }
}

Write-Host "Scanned $($repos.Count) Git repositories (stale threshold: $StaleDays days)" -ForegroundColor White
$rows | Format-Table -AutoSize
