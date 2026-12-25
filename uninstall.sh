#!/usr/bin/env bash
# uninstall.sh - revert every user-level change made by this project.
# Removes NO packages, NO personal files and NO unrelated configuration.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help)
      cat <<'EOF'
Usage: ./uninstall.sh [--dry-run]

Restores the baseline snapshot taken before the first install (see docs/rollback.md).
Packages stay installed. Your files are untouched. A snapshot of the current state is
taken first, so the uninstall itself can be undone with scripts/restore-backup.sh --backup <dir>.
EOF
      exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

(( EUID == 0 )) && die "run uninstall.sh as your normal user"

log_step "Uninstall (user-level configuration only)"
if [[ ! -e "$BACKUP_ROOT/baseline" ]]; then
  die "no baseline snapshot found in $(tilde "$BACKUP_ROOT"); nothing to restore"
fi
if (( ! DRY_RUN )); then
  read -r -p "This restores your pre-install configuration. Continue? [y/N] " reply </dev/tty || reply=""
  [[ "$reply" =~ ^[Yy]$ ]] || die "aborted"
fi
restore_args=(--baseline)
(( DRY_RUN )) && restore_args+=(--dry-run)
exec "$SCRIPT_DIR/scripts/restore-backup.sh" "${restore_args[@]}"
