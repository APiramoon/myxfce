#!/usr/bin/env bash
# shellcheck disable=SC2015  # 'check && ok || warn' is intentional: ok/warn always succeed
# doctor.sh - read-only health check: distro, XFCE 4.20, X11, GPU, packages, configuration,
# shortcut conflicts, panel layout, fonts, zsh, proxy state and system services.
# Changes nothing. Exit status: 0 = no failures, 1 = at least one FAIL.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

QUIET=0
for arg in "$@"; do
  case "$arg" in
    --quiet) QUIET=1 ;;
    -h|--help) echo "Usage: ./doctor.sh [--quiet]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
DRY_RUN=0; export DRY_RUN

PASS=0; WARNS=0; FAILS=0
ok()   { PASS=$((PASS+1));  (( QUIET )) || printf '  PASS  %s\n' "$*"; }
warn() { WARNS=$((WARNS+1)); printf '  WARN  %s\n' "$*"; }
fail() { FAILS=$((FAILS+1)); printf '  FAIL  %s\n' "$*"; }

detect_all
# The proxy state is per login session (XDG_RUNTIME_DIR); it is OFF after reboot or a new login.
PROXY_STATE="$(cat "${XDG_RUNTIME_DIR:-/tmp/xfce-workstation-$(id -u)}/xfce-workstation/proxy.state" 2>/dev/null || echo off)"

echo "xfce-workstation doctor"

# --- system -------------------------------------------------------------------------------
if (( IS_ARCH_COMPAT )); then ok "distribution: $OS_PRETTY"; else fail "not an Arch-based system ($OS_PRETTY)"; fi
if [[ "$XFCE_VERSION_DETECTED" == 4.20* ]]; then ok "XFCE $XFCE_VERSION_DETECTED"
elif [[ -n "$XFCE_VERSION_DETECTED" ]]; then warn "XFCE $XFCE_VERSION_DETECTED (configuration targets 4.20)"
else warn "XFCE not installed"; fi
if (( SESSION_X11_OK )); then ok "X11 session (XDG_SESSION_TYPE=$SESSION_TYPE)"; else warn "not an X11 session (type=$SESSION_TYPE); live settings cannot be verified"; fi
if (( HAS_NVIDIA )); then
  if [[ -n "$NVIDIA_DRIVER" ]]; then ok "NVIDIA proprietary driver $NVIDIA_DRIVER (not modified by this project)"
  else warn "NVIDIA GPU present but nvidia-smi does not respond"; fi
else
  ok "no NVIDIA GPU detected (driver checks skipped)"
fi
if (( FREE_KIB_HOME > 3 * 1024 * 1024 )); then ok "free space in \$HOME: $((FREE_KIB_HOME / 1024)) MiB"; else warn "low free space in \$HOME"; fi

# --- packages -----------------------------------------------------------------------------
# every essential package (packages/essential.txt); aur: entries are checked by name too
while IFS= read -r line; do
  line="${line%%#*}"; line="${line//[[:space:]]/}"; line="${line#aur:}"
  [[ -z "$line" ]] && continue
  if pkg_installed "$line"; then ok "essential package $line"; else warn "essential package $line not installed"; fi
done < "$REPO_ROOT/packages/essential.txt"
for pkg in xfwm4 xfce4-panel xfce4-settings xfce4-whiskermenu-plugin kitty zsh starship papirus-icon-theme ttf-jetbrains-mono-nerd inter-font; do
  if pkg_installed "$pkg"; then ok "package $pkg"; else warn "package $pkg not installed"; fi
done
for pkg in networkmanager network-manager-applet pipewire-pulse xfce4-screensaver file-roller; do
  if pkg_installed "$pkg"; then ok "package $pkg"; else warn "package $pkg not installed"; fi
done

# --- themes, icons, cursor, fonts ---------------------------------------------------------
[[ -d "$HOME/.local/share/themes/Nordic" || -d /usr/share/themes/Nordic ]] && ok "theme Nordic" || warn "theme Nordic missing (scripts/install-assets.sh)"
[[ -d "$HOME/.local/share/icons/phinger-cursors-dark" || -d /usr/share/icons/phinger-cursors-dark ]] && ok "cursor phinger-cursors-dark" || warn "cursor phinger-cursors-dark missing"
if have fc-match; then
  fam="$(fc-match -f '%{family[0]}' 'sans-serif:lang=fa' 2>/dev/null || true)"
  [[ "$fam" == *Vazirmatn* ]] && ok "Persian fallback resolves to Vazirmatn" || warn "Persian fallback resolves to '${fam:-none}' (install Vazirmatn)"
  fc-list 2>/dev/null | grep -i 'JetBrainsMono Nerd' >/dev/null && ok "JetBrainsMono Nerd Font present" || warn "JetBrainsMono Nerd Font missing"
fi

# --- configuration files present and correct ----------------------------------------------
for f in "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/xfce-workstation.zsh" "$HOME/.config/kitty/kitty.conf" "$HOME/.config/gtk-3.0/settings.ini" \
         "$HOME/.config/gtk-4.0/settings.ini" "$HOME/.config/fontconfig/fonts.conf" "$HOME/.config/starship.toml"; do
  if [[ -f "$f" ]]; then ok "config $(tilde "$f")"; else warn "config $(tilde "$f") missing (run install.sh)"; fi
done
if [[ -x "$HOME/.local/bin/xfce-proxy" ]]; then ok "proxy toggle installed"; else warn "proxy toggle missing"; fi
if [[ "$PROXY_STATE" == on ]]; then warn "phone proxy is ON (xfce-proxy off to restore direct access)"; else ok "phone proxy is OFF (default)"; fi

# --- zsh --------------------------------------------------------------------------------
ZSH_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
if have zsh; then
  bad=0
  while IFS= read -r -d '' f; do
    zsh -n "$f" 2>/dev/null || bad=1
  done < <(find "$ZSH_DIR" -maxdepth 2 -type f -print0 2>/dev/null)
  (( bad )) && fail "zsh syntax error in $(tilde "$ZSH_DIR")" || ok "zsh configuration syntax"
  if grep -qF '# >>> xfce-workstation >>>' "$HOME/.zshrc" 2>/dev/null; then
    ok "$(tilde "$HOME/.zshrc") sources the xfce-workstation block"
  else
    warn "$(tilde "$HOME/.zshrc") has no xfce-workstation block (run scripts/configure-zsh.sh)"
  fi
  [[ "$(basename -- "${SHELL:-}")" == zsh ]] && ok "login shell is zsh" || warn "login shell is not zsh (chsh -s /usr/bin/zsh)"
else
  warn "zsh not installed"
fi

# --- XFCE live state (only inside the session) --------------------------------------------
if xfconf_ready; then
  check_xfconf_value xfwm4 /general/theme Nordic && ok "xfwm4 theme Nordic" || warn "xfwm4 theme is not Nordic"
  check_xfconf_value xfwm4 /general/workspace_count 4 && ok "4 workspaces configured" || warn "workspace count is not 4"
  check_xfconf_value xsettings /Net/IconThemeName Papirus-Dark && ok "icon theme Papirus-Dark" || warn "icon theme is not Papirus-Dark"
  check_xfconf_value xfce4-session /general/LockCommand xflock4 && ok "screen lock command xflock4" || warn "lock command is not xflock4"
  panels="$(xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids 2>/dev/null | tr -s '\n' ' ' || true)"
  [[ -n "$panels" ]] && ok "panel-1 plugins: $panels" || warn "panel-1 plugin list missing"
  # duplicated keyboard bindings in the live configuration
  dupes="$(xfconf-query -c xfce4-keyboard-shortcuts -lv 2>/dev/null | awk '/custom/ {print $1}' | sort | uniq -d || true)"
  [[ -z "$dupes" ]] && ok "no duplicated keyboard bindings in the live configuration" || warn "duplicated shortcut keys: $(tr '\n' ' ' <<< "$dupes")"
else
  warn "xfconf not reachable: live XFCE checks skipped (run doctor.sh inside the XFCE session)"
fi

# --- system services (never enabled by this project; reported only) ------------------------
for svc in NetworkManager bluetooth; do
  if systemctl is-active --quiet "$svc" 2>/dev/null; then ok "service $svc active"
  else warn "service $svc not active (sudo systemctl enable --now $svc, if you use it)"; fi
done
if (( HAS_BATTERY )); then ok "battery detected"; fi
if (( HAS_KBD_BACKLIGHT )); then ok "keyboard backlight device detected"; fi

echo
echo "summary: $PASS passed, $WARNS warnings, $FAILS failures"
(( FAILS == 0 ))
