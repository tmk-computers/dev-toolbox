# dev-toolbox

A lightweight, **safe-by-default** collection of everyday developer utilities for **Windows (PowerShell)**, **macOS**, and **Linux (Bash)**.

Every destructive script runs in **dry-run mode by default** and requires an explicit `-Execute` (Windows) or `--execute` (macOS/Linux) flag before making any changes.

## What's Included

| Tool | Windows (PowerShell) | macOS / Linux (Bash) | Purpose |
| --- | --- | --- | --- |
| **Disk Cleanup** | [`windows/cleanup-dev-disk.ps1`](windows/cleanup-dev-disk.ps1) | [`unix/cleanup-dev-disk.sh`](unix/cleanup-dev-disk.sh) | Reclaim space from dev caches, build outputs, temp dumps, and Docker build cache. |
| **Port Doctor** | [`windows/port-doctor.ps1`](windows/port-doctor.ps1) | [`unix/port-doctor.sh`](unix/port-doctor.sh) | Find which process is holding a TCP port and optionally terminate it safely. |
| **System Health** | [`windows/sys-health.ps1`](windows/sys-health.ps1) | [`unix/sys-health.sh`](unix/sys-health.sh) | Instant snapshot of disk free space, memory, Docker usage, and installed dev runtimes. |
| **Env Doctor** | [`windows/env-doctor.ps1`](windows/env-doctor.ps1) | [`unix/env-doctor.sh`](unix/env-doctor.sh) | Validate `.env` against `.env.example` without ever printing secret values. |
| **Git Sweep** | [`windows/git-sweep.ps1`](windows/git-sweep.ps1) | [`unix/git-sweep.sh`](unix/git-sweep.sh) | Read-only scan for dirty working trees, unpushed commits, and stale local branches. |
| **Docker Reset** | [`windows/docker-reset.ps1`](windows/docker-reset.ps1) | [`unix/docker-reset.sh`](unix/docker-reset.sh) | Inspect containers/volumes and optionally stop containers or prune dangling images (named volumes always protected). |
| **Cert Check** | [`windows/cert-check.ps1`](windows/cert-check.ps1) | [`unix/cert-check.sh`](unix/cert-check.sh) | Check expiration dates for remote TLS endpoints or local `.crt`/`.pem` certificates. |
| **Big Files** | [`windows/big-files.ps1`](windows/big-files.ps1) | [`unix/big-files.sh`](unix/big-files.sh) | Fast top-N largest files finder avoiding symlinks/reparse points. |

## Quick Start

### Windows (PowerShell 5.1+ / 7+)

```powershell
# Safe disk cleanup (dry-run by default)
.\windows\cleanup-dev-disk.ps1
.\windows\cleanup-dev-disk.ps1 -All -Execute

# Everyday diagnostics
.\windows\port-doctor.ps1 -Port 3000
.\windows\sys-health.ps1
.\windows\env-doctor.ps1 -EnvFile .env -ExampleFile .env.example
.\windows\git-sweep.ps1 -Root D:\company\products
.\windows\docker-reset.ps1
.\windows\cert-check.ps1 -HostName example.com
.\windows\big-files.ps1 -Path D:\ -Top 15
```

### macOS & Linux (Bash)

```bash
chmod +x unix/*.sh

# Safe disk cleanup (dry-run by default)
./unix/cleanup-dev-disk.sh
./unix/cleanup-dev-disk.sh --all --execute

# Everyday diagnostics
./unix/port-doctor.sh 3000
./unix/sys-health.sh
./unix/env-doctor.sh .env .env.example
./unix/git-sweep.sh ~/projects
./unix/docker-reset.sh
./unix/cert-check.sh example.com
./unix/big-files.sh ~ 15
```

## Safety Principles

1. **Dry-run by default** — never delete, stop, or kill anything unless explicitly instructed.
2. **Never touch data** — no database files, Docker named volumes, `.git` directories, source code, or secret values are modified or printed.
3. **Zero external dependencies** — built only on native OS tools.
4. **Transparent reporting** — always shows before/after disk usage or clear status output.

## Roadmap

See [`docs/ROADMAP.md`](docs/ROADMAP.md) for status and future ideas.

## License

MIT — see [`LICENSE`](LICENSE).
