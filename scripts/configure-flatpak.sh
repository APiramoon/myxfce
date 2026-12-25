#!/usr/bin/env bash
# shellcheck disable=SC2015  # 'cmd && report_add OK || report_add WARN' is intentional
# scripts/configure-flatpak.sh - optional Flathub remote and theme/icon/font access for Flatpak apps.
#   * Flathub is added ONLY with --with-flathub, and only for the current user (--user).
#   * No system-wide remotes, no pacman.conf changes, no untrusted remotes.
#   * Overrides grant READ-ONLY access to the theme, icon, font and GTK config directories.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

WITH_FLATHUB=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    --with-flathub) WITH_FLATHUB=1 ;;
    -h|--help) echo "Usage: scripts/configure-flatpak.sh [--with-flathub] [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

log_step "Flatpak integration"
if ! have flatpak; then
  report_add INFO "flatpak not installed (install 'flatpak' from packages/recommended.txt to use it)"
  exit 0
fi

FLATHUB_URL="https://dl.flathub.org/repo/flathub.flatpakrepo"
if (( WITH_FLATHUB )); then
  if flatpak remotes --user --columns=name 2>/dev/null | grep -x flathub >/dev/null; then
    report_add OK "Flathub remote already configured (user)"
  elif (( DRY_RUN )); then
    log_info "[dry-run] flatpak remote-add --user --if-not-exists flathub $FLATHUB_URL"
  else
    flatpak remote-add --user --if-not-exists flathub "$FLATHUB_URL" \
      && report_add OK "Flathub remote added for the current user" \
      || report_add WARN "could not add Flathub remote"
  fi
else
  report_add INFO "Flathub not added (use --with-flathub to opt in)"
fi

# Read-only access so GTK apps can find the theme, icons, fonts and GTK settings.
OVERRIDES=(
  --filesystem=xdg-config/gtk-3.0:ro
  --filesystem=xdg-config/gtk-4.0:ro
  --filesystem=xdg-config/fontconfig:ro
  --filesystem=xdg-data/themes:ro
  --filesystem=xdg-data/icons:ro
  --filesystem=xdg-data/fonts:ro
  --filesystem=~/.icons:ro
)
if (( DRY_RUN )); then
  log_info "[dry-run] flatpak override --user ${OVERRIDES[*]}"
elif flatpak --user override "${OVERRIDES[@]}" 2>/dev/null; then
  report_add OK "Flatpak read-only overrides for theme, icons, fonts applied (user)"
else
  report_add WARN "Flatpak overrides could not be applied"
fi
report_add INFO "Flatpak GTK apps use their own runtime theme; host Nordic applies to native GTK apps only (see docs/troubleshooting.md)"
