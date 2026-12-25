#!/usr/bin/env bash
# update.sh - pull the latest version of this repository and re-apply the configuration.
# It does NOT run pacman -Syu. System upgrades remain a manual, reviewed step.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PASSTHROUGH=()

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      cat <<'EOF'
Usage: ./update.sh [--dry-run] [--minimal|--default|--full] [--no-packages] [--with-flathub]

1. git pull --ff-only in this repository (skipped if the working tree has local edits)
2. ./install.sh with the same options (a new snapshot is taken first)

Upgrading system packages is never done here. Run `sudo pacman -Syu` yourself after reading the news.
EOF
      exit 0 ;;
    --dry-run|--minimal|--default|--full|--no-packages|--with-flathub) PASSTHROUGH+=("$arg") ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

cd -- "$SCRIPT_DIR"
if git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if [[ -z "$(git -C "$SCRIPT_DIR" status --porcelain)" ]]; then
    git -C "$SCRIPT_DIR" pull --ff-only || echo "git pull failed; continuing with the local copy" >&2
  else
    echo "local changes detected in the repository; skipping git pull" >&2
  fi
fi

exec "$SCRIPT_DIR/install.sh" "${PASSTHROUGH[@]}"
