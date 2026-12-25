#!/usr/bin/env bash
# scripts/configure-proxy.sh - install the phone-tethering proxy toggle (user-level only).
# Installs files only. It never switches the proxy on: that is always an explicit user action.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-proxy.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "Phone proxy toggle"
deploy_file "$CONFIG_SRC/bin/xfce-proxy" "$HOME/.local/bin/xfce-proxy"
deploy_rendered "$CONFIG_SRC/applications/xfce-workstation-proxy-on.desktop" \
  "$HOME/.local/share/applications/xfce-workstation-proxy-on.desktop"
deploy_rendered "$CONFIG_SRC/applications/xfce-workstation-proxy-off.desktop" \
  "$HOME/.local/share/applications/xfce-workstation-proxy-off.desktop"
deploy_rendered "$CONFIG_SRC/applications/xfce-workstation-proxy-status.desktop" \
  "$HOME/.local/share/applications/xfce-workstation-proxy-status.desktop"

# The state is per login session ($XDG_RUNTIME_DIR), so it is always OFF after a reboot or new login.
if [[ "$("$CONFIG_SRC/bin/xfce-proxy" status | cut -d' ' -f2)" == on ]]; then
  report_add INFO "proxy is currently ON in this session (left unchanged by install; switch with: xfce-proxy off)"
else
  report_add OK "proxy is OFF; not enabled at install or boot"
fi
report_add OK "proxy toggle installed: xfce-proxy on|off|status|toggle (NetworkManager untouched)"
