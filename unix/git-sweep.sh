#!/usr/bin/env bash
# Scan a workspace for Git repos with uncommitted changes, unpushed commits,
# or stale local branches (strictly read-only).
set -euo pipefail

ROOT="${1:-.}"
STALE_DAYS="${2:-30}"
CUTOFF_EPOCH=$(( $(date +%s) - STALE_DAYS * 86400 ))

printf "%-45s %-20s %-6s %-8s %s\n" "REPO" "BRANCH" "DIRTY" "UNPUSHED" "STALE_BRANCHES"
printf "%-45s %-20s %-6s %-8s %s\n" "----" "------" "-----" "--------" "--------------"

while IFS= read -r -d '' gitdir; do
  repo="$(dirname "$gitdir")"
  branch="$(git -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'n/a')"
  dirty="$(git -C "$repo" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  ahead="$(git -C "$repo" rev-list --count '@{u}..HEAD' 2>/dev/null || echo 'n/a')"

  stale=0
  while IFS='|' read -r bname bepoch; do
    [[ -z "$bname" ]] && continue
    [[ "$bname" == "main" || "$bname" == "master" || "$bname" == "develop" ]] && continue
    if [[ "$bepoch" -lt "$CUTOFF_EPOCH" ]]; then
      stale=$((stale + 1))
    fi
  done < <(git -C "$repo" for-each-ref --format='%(refname:short)|%(committerdate:unix)' refs/heads/ 2>/dev/null || true)

  printf "%-45s %-20s %-6s %-8s %s\n" "$repo" "$branch" "$dirty" "$ahead" "$stale"
done < <(find "$ROOT" \( -name node_modules -o -name build -o -name dist -o -name .dart_tool \) -prune -o -name .git -type d -prune -print0)
