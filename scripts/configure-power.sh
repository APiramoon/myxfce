#!/usr/bin/env bash
# scripts/configure-power.sh - power manager: lock before suspend, lid handled by systemd-logind.
# systemd-logind's own configuration (/etc/systemd/logind.conf) is NOT modified.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-power.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

log_step "Power management"
apply_xfconf_tsv "$CONFIG_SRC/xfce4/xfconf/xfce4-power-manager.tsv" || true

if (( DRY_RUN == 0 )); then
  if have systemctl; then
    lid="$(systemctl show -p HandleLidSwitch --value 2>/dev/null || true)"
    report_add INFO "systemd-logind HandleLidSwitch=${lid:-unknown} (system setting, not changed)"
  fi
  if compgen -G '/sys/class/power_supply/BAT*' >/dev/null; then
    report_add OK "battery detected: battery notifications and power plugin active"
  else
    report_add INFO "no battery detected (desktop or VM); battery settings are harmless here"
  fi
fi
