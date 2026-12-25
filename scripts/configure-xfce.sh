#!/usr/bin/env bash
# scripts/configure-xfce.sh - window manager, XSettings, session lock, desktop, Thunar integration.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-xfce.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

XFCONF_DIR="$CONFIG_SRC/xfce4/xfconf"
ensure_backup

log_step "XFCE: window manager, settings, session"
apply_xfconf_tsv "$XFCONF_DIR/xfwm4.tsv" || true
apply_xfconf_tsv "$XFCONF_DIR/xsettings.tsv" || true
apply_xfconf_tsv "$XFCONF_DIR/xfce4-session.tsv" || true
apply_xfconf_tsv "$XFCONF_DIR/thunar-volman.tsv" || true
apply_xfconf_tsv "$XFCONF_DIR/xfdesktop.tsv" || true

log_step "Desktop wallpaper and icons"
pick_wallpaper() {
  local candidate
  for candidate in \
      /usr/share/wallpapers/cachyos-wallpapers/DarkStreaks.png \
      /usr/share/wallpapers/cachyos-wallpapers/Dracula.png \
      /usr/share/wallpapers/cachyos-wallpapers/Abstract.png \
      /usr/share/backgrounds/xfce/xfce-blue.jpg; do
    if [[ -r "$candidate" ]]; then
      printf '%s' "$candidate"; return 0
    fi
  done
  return 1
}

WALLPAPER="$(pick_wallpaper || true)"
CURRENT=""
if xfconf_ready; then
  CURRENT="$(xfconf-query -c xfdesktop -p /backdrop/screen0/monitor0/workspace0/last-image 2>/dev/null || true)"
fi
# Respect a wallpaper the user chose: only replace it when it is empty or was set by this project.
USER_CHOICE=0
if [[ -n "$CURRENT" && -r "$CURRENT" ]]; then
  case "$CURRENT" in
    /usr/share/wallpapers/cachyos-wallpapers/*|/usr/share/backgrounds/xfce/*) ;;
    *) USER_CHOICE=1 ;;
  esac
fi

if [[ -z "$WALLPAPER" ]]; then
  log_warn "no wallpaper found; install cachyos-wallpapers or xfce4-artwork and re-run"
  report_add WARN "no wallpaper file found; desktop background unchanged"
elif (( USER_CHOICE )); then
  log_info "keeping your wallpaper: $CURRENT"
  report_add OK "wallpaper left unchanged (your own choice: $CURRENT)"
elif xfconf_ready || (( DRY_RUN )); then
  MONITORS=("monitor0")
  if have xrandr && [[ -n "${DISPLAY:-}" ]]; then
    output="$(xrandr --query 2>/dev/null | awk '/ connected/ {print $1; exit}' || true)"
    [[ -n "$output" ]] && MONITORS+=("monitor$output")
  fi
  for monitor in "${MONITORS[@]}"; do
    for ws in 0 1 2 3; do
      base="/backdrop/screen0/$monitor/workspace$ws"
      xfconf_set xfdesktop "$base/last-image" string "$WALLPAPER"
      xfconf_set xfdesktop "$base/image-style" int 5
      xfconf_set xfdesktop "$base/image-show" bool true
    done
    xfconf_set xfdesktop "/backdrop/screen0/$monitor/last-image" string "$WALLPAPER"
  done
  report_add OK "wallpaper set: $WALLPAPER (monitors: ${MONITORS[*]})"
  log_ok "wallpaper: $WALLPAPER"
else
  report_add WARN "wallpaper not applied (xfconf not reachable)"
fi

log_step "Thunar integration (custom actions, portals)"
deploy_file "$CONFIG_SRC/Thunar/uca.xml" "$HOME/.config/Thunar/uca.xml"
deploy_file "$CONFIG_SRC/xdg-desktop-portal/xfce-portals.conf" "$HOME/.config/xdg-desktop-portal/xfce-portals.conf"

log_step "Validation hints"
if have xfwm4; then report_add OK "xfwm4 present"; else report_add WARN "xfwm4 missing"; fi
if [[ -d "$HOME/.themes/Nordic" || -d "$HOME/.local/share/themes/Nordic" ]]; then
  report_add OK "Nordic theme directory present"
else
  report_add WARN "Nordic theme directory missing (run scripts/install-assets.sh)"
fi
log_info "xfwm4 applies most window-manager settings live. To force a reload: xfwm4 --replace &"
