#!/usr/bin/env bash
# Inspect Docker containers, volumes, and dangling images; optionally prune
# ONLY dangling images and stop running containers (NEVER touches named volumes).
set -euo pipefail

STOP_ALL=false
PRUNE_DANGLING=false
EXECUTE=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --stop-all) STOP_ALL=true ;;
    --prune-dangling) PRUNE_DANGLING=true ;;
    --execute) EXECUTE=true ;;
    -h|--help)
      echo "Usage: $(basename "$0") [--stop-all] [--prune-dangling] [--execute]"
      exit 0 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
  shift
done

if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  echo "Docker engine is not running or CLI missing."
  exit 1
fi

MODE="DRY-RUN"
$EXECUTE && MODE="EXECUTE"
echo "=== DOCKER RESET  |  Mode: $MODE ==="
docker system df

echo ""
echo "--- CONTAINERS ---"
docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'

echo ""
echo "--- NAMED VOLUMES (ALWAYS PROTECTED) ---"
docker volume ls --format '{{.Name}}' | grep -Ev '^[0-9a-f]{64}$' | sed 's/^/  [PROTECTED] /' || true

if $STOP_ALL; then
  running="$(docker ps -q)"
  if [[ -n "$running" ]]; then
    if $EXECUTE; then
      echo ""
      echo "[RUN] Stopping running containers..."
      docker stop $running
    else
      echo ""
      echo "[DRY-RUN] Would stop running containers."
    fi
  else
    echo ""
    echo "No running containers to stop."
  fi
fi

if $PRUNE_DANGLING; then
  if $EXECUTE; then
    echo ""
    echo "[RUN] Pruning dangling images..."
    docker image prune -f
    docker system df
  else
    echo ""
    echo "[DRY-RUN] Would run: docker image prune -f (volumes untouched)"
  fi
fi

if ! $EXECUTE; then
  echo ""
  echo "NOTE: Dry-run only. Pass --execute with --stop-all and/or --prune-dangling to apply."
fi
