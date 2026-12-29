#!/usr/bin/env bash
# Validate a .env file against .env.example WITHOUT printing secret values.
set -euo pipefail

ENV_FILE="${1:-.env}"
EXAMPLE_FILE="${2:-.env.example}"

if [[ ! -f "$EXAMPLE_FILE" ]]; then
  echo "Example file not found: $EXAMPLE_FILE"
  exit 1
fi
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Target env file not found: $ENV_FILE"
  exit 1
fi

extract_keys() {
  grep -E '^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=' "$1" | sed -E 's/^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/' | sort -u
}

expected="$(extract_keys "$EXAMPLE_FILE")"
actual="$(extract_keys "$ENV_FILE")"

missing="$(comm -23 <(echo "$expected") <(echo "$actual"))"
extra="$(comm -13 <(echo "$expected") <(echo "$actual"))"
empty="$(grep -E '^[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=[[:space:]]*$' "$ENV_FILE" | sed -E 's/^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*)=.*/\1/' | sort -u || true)"

echo "Comparing $ENV_FILE against $EXAMPLE_FILE (values hidden)"
exit_code=0

if [[ -n "$missing" ]]; then
  echo ""
  echo "[MISSING] Required keys not in $ENV_FILE:"
  echo "$missing" | sed 's/^/  - /'
  exit_code=1
fi
if [[ -n "$empty" ]]; then
  echo ""
  echo "[EMPTY] Keys present with empty value:"
  echo "$empty" | sed 's/^/  - /'
fi
if [[ -n "$extra" ]]; then
  echo ""
  echo "[EXTRA] Keys in $ENV_FILE not listed in $EXAMPLE_FILE:"
  echo "$extra" | sed 's/^/  - /'
fi
if [[ -z "$missing" && -z "$empty" ]]; then
  echo ""
  echo "[OK] All expected keys are present and non-empty."
fi

exit "$exit_code"
