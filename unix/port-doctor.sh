#!/usr/bin/env bash
# Find which process is listening on a TCP port (macOS & Linux) and optionally stop it.
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <port> [--kill]"
  exit 1
fi

PORT="$1"
KILL=false
[[ "${2:-}" == "--kill" ]] && KILL=true

PIDS=""
if command -v lsof >/dev/null 2>&1; then
  PIDS="$(lsof -tiTCP:"$PORT" -sTCP:LISTEN || true)"
elif command -v ss >/dev/null 2>&1; then
  PIDS="$(ss -lptn "sport = :$PORT" | sed -n 's/.*pid=\([0-9]*\).*/\1/p' | sort -u || true)"
else
  echo "Error: neither 'lsof' nor 'ss' is available."
  exit 1
fi

if [[ -z "$PIDS" ]]; then
  echo "No process is listening on port $PORT."
  exit 0
fi

for pid in $PIDS; do
  name="$(ps -p "$pid" -o comm= 2>/dev/null || echo 'unknown')"
  echo "Port $PORT -> PID $pid ($name)"
  if $KILL; then
    kill -9 "$pid" 2>/dev/null || true
    echo "  Stopped PID $pid."
  fi
done

if ! $KILL; then
  echo "Tip: Re-run with --kill to terminate."
fi
