#!/usr/bin/env bash
# scripts/configure-gtk.sh - GTK 3 and GTK 4 settings, default cursor theme.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-gtk.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "GTK 3 / GTK 4 settings"
deploy_file "$CONFIG_SRC/gtk-3.0/settings.ini" "$HOME/.config/gtk-3.0/settings.ini"
deploy_file "$CONFIG_SRC/gtk-4.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"

log_step "Default X cursor"
deploy_file "$CONFIG_SRC/icons-default/index.theme" "$HOME/.icons/default/index.theme"

if [[ ! -d "$HOME/.local/share/icons/phinger-cursors-dark" && ! -d /usr/share/icons/phinger-cursors-dark ]]; then
  report_add WARN "phinger-cursors-dark not installed yet (run scripts/install-assets.sh)"
fi
if [[ ! -d "$HOME/.local/share/themes/Nordic" && ! -d /usr/share/themes/Nordic ]]; then
  report_add WARN "Nordic theme not installed yet (run scripts/install-assets.sh)"
fi
report_add OK "GTK 3/4 settings and default cursor deployed"
