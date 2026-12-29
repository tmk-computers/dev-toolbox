#!/usr/bin/env bash
# Quick health snapshot of disk, memory, Docker, and common dev runtimes (macOS & Linux).
set -euo pipefail

OS="$(uname -s)"
echo "=== SYSTEM ($OS) ==="
uname -srm

echo ""
echo "=== DISKS ==="
df -h / "$HOME" 2>/dev/null || df -h /

echo ""
echo "=== MEMORY ==="
if [[ "$OS" == "Linux" ]] && command -v free >/dev/null 2>&1; then
  free -h
elif [[ "$OS" == "Darwin" ]]; then
  vm_stat | head -n 6
fi

echo ""
echo "=== DEV RUNTIMES ==="
for tool in git node npm dotnet python3 flutter docker; do
  if command -v "$tool" >/dev/null 2>&1; then
    ver="$("$tool" --version 2>&1 | head -n 1 || true)"
    printf "  %-10s %s\n" "$tool" "$ver"
  else
    printf "  %-10s (not found)\n" "$tool"
  fi
done

echo ""
echo "=== DOCKER ==="
if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
  docker system df
else
  echo "  Docker engine not running or CLI missing."
fi
