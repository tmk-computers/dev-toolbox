#!/usr/bin/env bash
# Fast report of the top-N largest files without following symlinks (macOS & Linux).
set -euo pipefail

TARGET="${1:-.}"
TOP="${2:-20}"

echo "Top $TOP largest files under $TARGET"
if [[ "$(uname -s)" == "Linux" ]]; then
  find "$TARGET" -xdev -type f -printf '%s\t%TY-%Tm-%Td\t%p\n' 2>/dev/null \
    | sort -rn | head -n "$TOP" \
    | awk -F'\t' '{ printf "%8.1f MB  %s  %s\n", $1/1048576, $2, $3 }'
else
  # macOS (BSD find)
  find "$TARGET" -xdev -type f -exec stat -f '%z %Sm %N' -t '%Y-%m-%d' {} + 2>/dev/null \
    | sort -rn | head -n "$TOP" \
    | awk '{ size=$1/1048576; d=$2; $1=""; $2=""; printf "%8.1f MB  %s %s\n", size, d, $0 }'
fi
