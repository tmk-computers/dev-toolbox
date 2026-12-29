# dev-toolbox

A lightweight, **safe-by-default** collection of everyday developer utilities for **Windows (PowerShell)**, **macOS**, and **Linux (Bash)**.

Every destructive script runs in **dry-run mode by default** and requires an explicit `-Execute` (Windows) or `--execute` (macOS/Linux) flag before making any changes.

## What's Included

| Tool | Windows (PowerShell) | macOS / Linux (Bash) | Purpose |
| --- | --- | --- | --- |
| **Disk Cleanup** | [`windows/cleanup-dev-disk.ps1`](windows/cleanup-dev-disk.ps1) | [`unix/cleanup-dev-disk.sh`](unix/cleanup-dev-disk.sh) | Reclaim space from dev caches (`npm`, `Gradle`, `NuGet`, `pip`, `Pub`, `Yarn`, `Composer`, Homebrew/Xcode on macOS, APT/journal on Linux), build outputs, temp dumps, and Docker build cache. |
| **Port Doctor** | [`windows/port-doctor.ps1`](windows/port-doctor.ps1) | [`unix/port-doctor.sh`](unix/port-doctor.sh) | Find which process is holding a TCP port and optionally terminate it safely. |
| **System Health** | [`windows/sys-health.ps1`](windows/sys-health.ps1) | [`unix/sys-health.sh`](unix/sys-health.sh) | Instant snapshot of disk free space, memory, Docker usage, and installed dev runtimes. |

## Quick Start

### Windows (PowerShell 5.1+ / 7+)

```powershell
# Safe dry-run disk cleanup preview
.\windows\cleanup-dev-disk.ps1

# Execute safe cleanup (caches + build outputs + temp + Docker build cache)
.\windows\cleanup-dev-disk.ps1 -All -Execute

# Check who is using port 3000 (and optionally stop it)
.\windows\port-doctor.ps1 -Port 3000
.\windows\port-doctor.ps1 -Port 3000 -Kill

# System & toolchain health check
.\windows\sys-health.ps1
```

### macOS & Linux (Bash)

```bash
chmod +x unix/*.sh

# Safe dry-run disk cleanup preview
./unix/cleanup-dev-disk.sh

# Execute safe cleanup
./unix/cleanup-dev-disk.sh --all --execute

# Check who is using port 3000 (and optionally stop it)
./unix/port-doctor.sh 3000
./unix/port-doctor.sh 3000 --kill

# System & toolchain health check
./unix/sys-health.sh
```

## Safety Principles

1. **Dry-run by default** — never delete or kill anything unless explicitly instructed.
2. **Never touch data** — no database files, Docker volumes, `.git` directories, source code, or credentials are modified.
3. **Zero external dependencies** — built only on native OS tools (PowerShell, Bash, `lsof`/`ss`, `df`, `docker` CLI if installed).
4. **Transparent reporting** — always shows before/after disk usage or process details.

## Roadmap

See [`docs/ROADMAP.md`](docs/ROADMAP.md) for planned utilities.

## License

MIT — see [`LICENSE`](LICENSE).
