#!/usr/bin/env bash
# scripts/configure-panel.sh - one top panel: menu | workspaces | tasklist | tray and indicators | clock.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-panel.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "Panel layout"
# The layout is set as a whole (plugin-ids array), so re-running never duplicates plugins.
apply_xfconf_tsv "$CONFIG_SRC/xfce4/xfconf/xfce4-panel.tsv" || true

log_step "Whisker Menu settings"
deploy_file "$CONFIG_SRC/xfce4/panel/whiskermenu-1.rc" "$HOME/.config/xfce4/panel/whiskermenu-1.rc"

if (( DRY_RUN == 0 )) && xfconf_ready && pgrep -x xfce4-panel >/dev/null 2>&1; then
  xfce4-panel -r >/dev/null 2>&1 || true
  report_add OK "panel restarted to apply layout"
elif (( DRY_RUN == 0 )); then
  report_add INFO "panel layout stored; it applies at next XFCE login (or run: xfce4-panel -r)"
fi
