#!/usr/bin/env bash
# scripts/configure-shortcuts.sh - keyboard shortcuts (window manager + commands), with conflict checks.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-shortcuts.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

SHORTCUTS="$CONFIG_SRC/xfce4/xfconf/xfce4-keyboard-shortcuts.tsv"

log_step "Shortcut conflict check"
dupes="$(awk -F'\t' '$1 !~ /^#/ && NF>=4 {print $2}' "$SHORTCUTS" | sort | uniq -d)"
if [[ -n "$dupes" ]]; then
  report_add FAIL "duplicate shortcut keys in $(basename -- "$SHORTCUTS"): $dupes"
  die "duplicate shortcut keys: $dupes"
fi
report_add OK "no duplicate key bindings in the shortcut table"

log_step "Applying shortcuts"
apply_xfconf_tsv "$SHORTCUTS" || true

# Keyboard backlight keys: only when the hardware exposes a keyboard backlight.
if compgen -G '/sys/class/leds/*kbd_backlight*' >/dev/null; then
  if (( DRY_RUN )) || xfconf_ready; then
    xfconf_set xfce4-keyboard-shortcuts "/commands/custom/XF86KbdBrightnessUp" string 'brightnessctl -d *kbd_backlight* set +10%'
    xfconf_set xfce4-keyboard-shortcuts "/commands/custom/XF86KbdBrightnessDown" string 'brightnessctl -d *kbd_backlight* set 10%-'
    report_add OK "keyboard backlight keys bound (hardware detected)"
  fi
else
  report_add INFO "no keyboard backlight device detected; backlight keys not bound"
fi
