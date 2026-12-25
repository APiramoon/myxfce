#!/usr/bin/env bash
# shellcheck disable=SC2015  # 'cmd && report_add OK || report_add WARN' is intentional
# scripts/configure-fonts.sh - fontconfig rendering, Persian/Arabic fallback, verification.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-fonts.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "Fontconfig"
deploy_file "$CONFIG_SRC/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"

if (( DRY_RUN == 0 )) && have fc-cache; then
  fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
fi

if (( DRY_RUN == 0 )) && have fc-match; then
  check_family() {
    local pattern="$1" expect="$2" got
    got="$(fc-match -f '%{family[0]}' "$pattern" 2>/dev/null || true)"
    if [[ "$got" == *"$expect"* ]]; then
      report_add OK "font '$pattern' -> $got"
    else
      report_add WARN "font '$pattern' resolves to '${got:-nothing}' (expected $expect)"
    fi
  }
  check_family "Inter" "Inter"
  check_family "monospace" "JetBrainsMono"
  check_family "sans-serif:lang=fa" "Vazirmatn"
  check_family "sans-serif:lang=ar" "Vazirmatn"
  fc-list 2>/dev/null | grep -i 'JetBrainsMono Nerd' >/dev/null \
    && report_add OK "JetBrainsMono Nerd Font installed" \
    || report_add WARN "JetBrainsMono Nerd Font not found (ttf-jetbrains-mono-nerd)"
  fc-list 2>/dev/null | grep -i 'Noto Sans Arabic' >/dev/null \
    && report_add OK "Noto Sans Arabic installed" \
    || report_add WARN "Noto Sans Arabic not found (package noto-fonts)"
else
  log_info "[dry-run or no fontconfig tools] verification skipped"
fi
