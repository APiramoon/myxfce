#!/usr/bin/env bash
# scripts/restore-backup.sh - return managed user configuration to a recorded state.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

MODE="baseline"
TARGET=""

usage() {
  cat <<'EOF'
Usage: scripts/restore-backup.sh [--baseline | --latest | --backup DIR | --list] [--dry-run]

  --baseline     restore the state from before the first install (default)
  --latest       restore the state from the most recent snapshot
  --backup DIR   restore a specific snapshot directory (see --list)
  --list         list available snapshots
  --dry-run      show what would be restored

Before restoring, a snapshot of the current state is written, so a restore can itself be undone.
Packages are never removed. Only the paths listed in lib/backup.sh MANAGED_ROOTS are touched.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --baseline) MODE="baseline" ;;
    --latest)   MODE="latest" ;;
    --backup)   MODE="explicit"; TARGET="${2:-}"; shift ;;
    --list)     MODE="list" ;;
    --dry-run)  DRY_RUN=1; export DRY_RUN ;;
    -h|--help)  usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done

if [[ "$MODE" == list ]]; then
  log_step "Snapshots in $(tilde "$BACKUP_ROOT")"
  if compgen -G "$BACKUP_ROOT/*-*" >/dev/null; then
    for d in "$BACKUP_ROOT"/*-*; do
      printf '  %s\n' "$(tilde "$d")"
    done
  else
    log_info "none yet"
  fi
  exit 0
fi

case "$MODE" in
  baseline) SOURCE="$BACKUP_ROOT/baseline" ;;
  latest)   SOURCE="$BACKUP_ROOT/latest" ;;
  explicit) SOURCE="$TARGET" ;;
esac

[[ -n "${SOURCE:-}" && -f "$SOURCE/roots.tsv" ]] || die "snapshot not found: ${SOURCE:-<none>}"
SOURCE="$(cd -- "$SOURCE" && pwd -P)"

log_step "Restore from $(tilde "$SOURCE")"
if (( ! DRY_RUN )); then
  # Safety net: the current state is saved before anything is removed.
  backup_snapshot "pre-restore"
fi
restore_snapshot "$SOURCE"

if (( ! DRY_RUN )); then
  # Make the running session pick up the restored XFCE settings.
  pkill -x xfconfd >/dev/null 2>&1 || true
  if pgrep -x xfce4-panel >/dev/null 2>&1; then
    xfce4-panel -r >/dev/null 2>&1 || true
  fi
  if have fc-cache; then fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true; fi
  log_ok "restore finished. Log out and back in (or run: xfwm4 --replace &) to fully apply."
  report_add OK "restored from $SOURCE"
fi
