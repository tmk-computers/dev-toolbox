#!/usr/bin/env bash
# Check TLS certificate expiration dates for a remote host or local cert file.
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $(basename "$0") <hostname[:port] | path/to/cert.pem>"
  exit 1
fi

TARGET="$1"
if ! command -v openssl >/dev/null 2>&1; then
  echo "Error: openssl is required."
  exit 1
fi

if [[ -f "$TARGET" ]]; then
  openssl x509 -in "$TARGET" -noout -subject -issuer -dates
else
  HOST="${TARGET%%:*}"
  PORT="${TARGET##*:}"
  [[ "$PORT" == "$TARGET" ]] && PORT=443
  echo | openssl s_client -servername "$HOST" -connect "$HOST:$PORT" 2>/dev/null \
    | openssl x509 -noout -subject -issuer -dates
fi
