#!/usr/bin/env bash
# Safe, repeatable developer disk cleanup for macOS and Linux.
# Runs in DRY-RUN mode by default unless --execute is passed.
set -euo pipefail

ALL=false
CACHES=false
BUILD_OUTPUTS=false
DOCKER_CACHE=false
SYSTEM_CACHE=false
EXECUTE=false
PRODUCTS_ROOT="${PRODUCTS_ROOT:-$HOME/projects}"

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Options:
  --all                 Select caches, build outputs, system cache, and docker cache
  --caches              Clean npm, yarn, pnpm, pip, gradle, maven, nuget, pub caches
  --build-outputs       Remove regenerable build/node_modules dirs under --products-root
  --system-cache        macOS: Homebrew/Xcode DerivedData; Linux: APT/journal hints
  --docker-cache        Run 'docker builder prune -af' (never deletes volumes)
  --products-root PATH  Root directory to scan for build outputs (default: \$HOME/projects)
  --execute             Actually perform deletions (default is dry-run)
  -h, --help            Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --all) ALL=true ;;
    --caches) CACHES=true ;;
    --build-outputs) BUILD_OUTPUTS=true ;;
    --system-cache) SYSTEM_CACHE=true ;;
    --docker-cache) DOCKER_CACHE=true ;;
    --products-root) PRODUCTS_ROOT="$2"; shift ;;
    --execute) EXECUTE=true ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
  shift
done

if ! $ALL && ! $CACHES && ! $BUILD_OUTPUTS && ! $SYSTEM_CACHE && ! $DOCKER_CACHE; then
  ALL=true
fi
if $ALL; then
  CACHES=true
  BUILD_OUTPUTS=true
  SYSTEM_CACHE=true
  DOCKER_CACHE=true
fi

OS="$(uname -s)"
MODE="DRY-RUN (no deletions)"
$EXECUTE && MODE="EXECUTE"

echo "============================================================"
echo " dev-toolbox Disk Cleanup ($OS)  |  Mode: $MODE"
echo "============================================================"
echo "--- BEFORE ---"
df -h / "$HOME" 2>/dev/null || df -h /

rm_dir() {
  local target="$1"
  local label="$2"
  [[ -e "$target" ]] || return 0
  if $EXECUTE; then
    echo "  [REMOVE]  $target ($label)"
    rm -rf "$target"
  else
    echo "  [DRY-RUN] Would remove: $target ($label)"
  fi
}

if $CACHES; then
  echo ""
  echo "--- [1] Development Caches ---"
  if command -v npm >/dev/null 2>&1; then
    if $EXECUTE; then npm cache clean --force >/dev/null 2>&1 || true; else echo "  [DRY-RUN] Would run: npm cache clean --force"; fi
  fi
  if command -v pip3 >/dev/null 2>&1; then
    if $EXECUTE; then pip3 cache purge >/dev/null 2>&1 || true; else echo "  [DRY-RUN] Would run: pip3 cache purge"; fi
  fi
  if command -v dotnet >/dev/null 2>&1; then
    if $EXECUTE; then dotnet nuget locals http-cache --clear >/dev/null 2>&1 || true; else echo "  [DRY-RUN] Would run: dotnet nuget locals http-cache --clear"; fi
  fi
  rm_dir "$HOME/.gradle/caches" "Gradle caches"
  rm_dir "$HOME/.npm" "npm cache"
  rm_dir "$HOME/.pub-cache" "Dart/Flutter Pub cache"
  rm_dir "$HOME/.cache/pip" "pip cache"
  rm_dir "$HOME/.cache/yarn" "Yarn cache"
  rm_dir "$HOME/.cache/composer" "Composer cache"
fi

if $BUILD_OUTPUTS; then
  echo ""
  echo "--- [2] Project Build Outputs ($PRODUCTS_ROOT) ---"
  if [[ -d "$PRODUCTS_ROOT" ]]; then
    while IFS= read -r -d '' dir; do
      if $EXECUTE; then
        echo "  [REMOVE]  $dir"
        rm -rf "$dir"
      else
        echo "  [DRY-RUN] Would remove: $dir"
      fi
    done < <(find "$PRODUCTS_ROOT" -path "*/.git" -prune -o \
      \( -name "node_modules" -o -name "bin" -o -name "obj" -o -name "dist" -o -name "build" -o -name ".dart_tool" \) \
      -type d -prune -print0)
  else
    echo "  [SKIP]    Directory not found: $PRODUCTS_ROOT"
  fi
fi

if $SYSTEM_CACHE; then
  echo ""
  echo "--- [3] OS Developer Caches ($OS) ---"
  if [[ "$OS" == "Darwin" ]]; then
    if command -v brew >/dev/null 2>&1; then
      if $EXECUTE; then brew cleanup -s || true; else echo "  [DRY-RUN] Would run: brew cleanup -s"; fi
    fi
    rm_dir "$HOME/Library/Developer/Xcode/DerivedData" "Xcode DerivedData"
  elif [[ "$OS" == "Linux" ]]; then
    echo "  [INFO] On Linux, run manually with sudo if desired:"
    echo "         sudo apt-get clean && sudo journalctl --vacuum-time=7d"
  fi
fi

if $DOCKER_CACHE; then
  echo ""
  echo "--- [4] Docker Build Cache ---"
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    if $EXECUTE; then
      docker builder prune -af
      docker system df
    else
      echo "  [DRY-RUN] Would run: docker builder prune -af"
      docker system df
    fi
  else
    echo "  [SKIP]    Docker engine not running or CLI missing."
  fi
fi

echo ""
echo "--- AFTER ---"
df -h / "$HOME" 2>/dev/null || df -h /
if ! $EXECUTE; then
  echo ""
  echo "NOTE: Dry-run complete. Re-run with --execute to apply changes."
fi
