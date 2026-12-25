#!/usr/bin/env bash
# scripts/configure-terminal.sh - Kitty terminal: theme, JetBrains Mono Nerd Font, tabs, clipboard, shell integration.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-terminal.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "Kitty terminal"
if ! have kitty; then
  report_add WARN "kitty is not installed; configuration deployed but unused until 'kitty' is installed"
fi
deploy_file "$CONFIG_SRC/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
deploy_file "$CONFIG_SRC/kitty/xfce-workstation-theme.conf" "$HOME/.config/kitty/xfce-workstation-theme.conf"
report_add OK "Kitty configuration deployed"
