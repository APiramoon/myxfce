#!/usr/bin/env bash
# scripts/install-assets.sh - install themes, cursor and fonts that are not in the Arch repositories.
#
# Every download is pinned to an exact commit or release and verified with sha256 before it is used.
# Installed to user directories only. Nothing is installed system-wide.
#
#   Nordic GTK/xfwm4 theme   GPL-3.0      github.com/EliverLara/Nordic           (pinned commit)
#   phinger-cursors          CC-BY-SA-4.0 github.com/phisch/phinger-cursors      (release v2.2)
#   Vazirmatn (Persian/Arabic) OFL-1.1    github.com/rastikerdar/vazirmatn      (pinned commit)
#
# Papirus icons, Inter, JetBrains Mono Nerd Font, Noto and Kitty come from the Arch repositories
# (see packages/essential.txt).
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/install-assets.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

# ---- pinned sources ---------------------------------------------------------------------------
NORDIC_URL="https://codeload.github.com/EliverLara/Nordic/tar.gz/be5bda37ba01139650e34238336e58e065d2f406"
NORDIC_SHA256="0f546993fd2ad65ed17b0534a6ec7da3e76a99139820f6e79f82f1372f9a20d3"

PHINGER_URL="https://github.com/phisch/phinger-cursors/releases/download/v2.2/phinger-cursors-variants.tar.bz2"
PHINGER_SHA256="46d4cfc30a38c19cada3339027b5a78f7b0bf74f3220eba7001c4fdd9d5a6e56"

VAZIR_COMMIT="6e553e33489a8f9dfaccc76860a2e3f3c1e66de7"
VAZIR_BASE="https://github.com/rastikerdar/vazirmatn/raw/$VAZIR_COMMIT/fonts/ttf"
# name sha256
VAZIR_FILES=(
  "Vazirmatn-Light.ttf 9ab4f094b861b7d4e318f01953b9771ddeb189d7c79bbb3989d5a95a4b07ff60"
  "Vazirmatn-Regular.ttf b69fd4c680b8f3f225feabcc655a2c585d97627b8f5f5c0f9985e894069f3a56"
  "Vazirmatn-Medium.ttf b986623e4ddef10755e04be39f8ea7bcb1dc08bfe8dd0aa6af395736f256ad4a"
  "Vazirmatn-SemiBold.ttf 3f239d8364c14ee32c46b6839fa197c28958358b82a9673d2c6acc8506d78bc5"
  "Vazirmatn-Bold.ttf f635fdbea28f265de395ba83b4b1570dcf2f58d13c65469e61903b1c2d2ae723"
)

THEMES_DIR="$HOME/.local/share/themes"
ICONS_DIR="$HOME/.local/share/icons"
FONTS_DIR="$HOME/.local/share/fonts/Vazirmatn"

# fetch_verified URL SHA256 OUTFILE
fetch_verified() {
  local url="$1" sha="$2" out="$3"
  mkdir -p -- "$(dirname -- "$out")"
  if [[ -f "$out" ]] && printf '%s  %s\n' "$sha" "$out" | sha256sum -c --status; then
    return 0
  fi
  if ! curl -fL --retry 3 --connect-timeout 20 -o "$out.part" "$url"; then
    rm -f -- "$out.part"
    return 1
  fi
  mv -f -- "$out.part" "$out"
  if ! printf '%s  %s\n' "$sha" "$out" | sha256sum -c --status; then
    rm -f -- "$out"
    log_err "checksum mismatch for $url - refusing to use it"
    return 1
  fi
}

install_nordic() {
  local dest="$THEMES_DIR/Nordic" archive tmp item stamp="$THEMES_DIR/Nordic/.xfce-workstation.sha256"
  if [[ -f "$stamp" ]] && [[ "$(<"$stamp")" == "$NORDIC_SHA256" ]]; then
    log_info "unchanged  $(tilde "$dest")"; report_add SKIP "Nordic theme already current"; return 0
  fi
  if (( DRY_RUN )); then log_info "[dry-run] would install Nordic theme to $(tilde "$dest")"; return 0; fi
  archive="$CACHE_DIR/nordic-$NORDIC_SHA256.tar.gz"
  fetch_verified "$NORDIC_URL" "$NORDIC_SHA256" "$archive" || { report_add WARN "Nordic download/verification failed"; return 1; }
  tmp="$(mktemp -d)"
  tar -xzf "$archive" -C "$tmp" --strip-components=1
  rm -rf -- "$dest"
  mkdir -p -- "$dest"
  for item in index.theme gtk-2.0 gtk-3.0 gtk-4.0 xfwm4 metacity-1 LICENSE; do
    [[ -e "$tmp/$item" ]] && cp -a -- "$tmp/$item" "$dest/"
  done
  printf '%s' "$NORDIC_SHA256" > "$stamp"
  rm -rf -- "$tmp"
  record_change "$dest"
  log_ok "installed  Nordic theme (GPL-3.0) -> $(tilde "$dest")"
  report_add OK "Nordic GTK/xfwm4 theme installed (pinned commit be5bda3)"
}

install_phinger() {
  local archive tmp variant dest stamp
  archive="$CACHE_DIR/phinger-cursors-v2.2.tar.bz2"
  if (( DRY_RUN )); then log_info "[dry-run] would install phinger-cursors (dark, light) to $(tilde "$ICONS_DIR")"; return 0; fi
  fetch_verified "$PHINGER_URL" "$PHINGER_SHA256" "$archive" || { report_add WARN "phinger-cursors download/verification failed"; return 1; }
  tmp="$(mktemp -d)"
  tar -xjf "$archive" -C "$tmp"
  for variant in phinger-cursors-dark phinger-cursors-light; do
    if [[ ! -d "$tmp/$variant" ]]; then
      log_warn "variant $variant not found in archive"; continue
    fi
    dest="$ICONS_DIR/$variant"
    stamp="$dest/.xfce-workstation.sha256"
    if [[ -f "$stamp" ]] && [[ "$(<"$stamp")" == "$PHINGER_SHA256" ]]; then
      log_info "unchanged  $(tilde "$dest")"; continue
    fi
    rm -rf -- "$dest"
    mkdir -p -- "$ICONS_DIR"
    cp -a -- "$tmp/$variant" "$dest"
    printf '%s' "$PHINGER_SHA256" > "$stamp"
    record_change "$dest"
    log_ok "installed  $variant (CC-BY-SA-4.0) -> $(tilde "$dest")"
  done
  rm -rf -- "$tmp"
  report_add OK "phinger cursors installed (dark/light, release v2.2)"
}

install_vazirmatn() {
  local line name sha out ok=1
  if (( DRY_RUN )); then log_info "[dry-run] would install Vazirmatn (5 weights) to $(tilde "$FONTS_DIR")"; return 0; fi
  mkdir -p -- "$FONTS_DIR"
  for line in "${VAZIR_FILES[@]}"; do
    name="${line% *}"; sha="${line##* }"
    out="$FONTS_DIR/$name"
    if [[ -f "$out" ]] && printf '%s  %s\n' "$sha" "$out" | sha256sum -c --status; then
      continue
    fi
    if fetch_verified "$VAZIR_BASE/$name" "$sha" "$out"; then
      record_change "$out"
    else
      ok=0
    fi
  done
  if (( ok )); then
    report_add OK "Vazirmatn installed (commit ${VAZIR_COMMIT:0:7}, OFL-1.1)"
    log_ok "Vazirmatn fonts ready in $(tilde "$FONTS_DIR")"
  else
    report_add WARN "Vazirmatn not fully installed; Persian fallback will use Noto Sans Arabic"
  fi
  have fc-cache && fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
}

check_repo_assets() {
  if [[ -d /usr/share/icons/Papirus-Dark || -d "$HOME/.local/share/icons/Papirus-Dark" ]]; then
    report_add OK "Papirus-Dark icon theme present"
  else
    report_add WARN "Papirus-Dark not found (installed by packages/essential.txt)"
    log_warn "Papirus-Dark icon theme not found; install papirus-icon-theme"
  fi
  if compgen -G "/usr/share/wallpapers/cachyos-wallpapers/*.png" >/dev/null; then
    report_add OK "cachyos-wallpapers package present (wallpapers are referenced, not bundled)"
  else
    report_add INFO "cachyos-wallpapers not installed; the XFCE default wallpaper will be used"
  fi
}

log_step "Assets"
install_nordic || true
install_phinger || true
install_vazirmatn || true
check_repo_assets
