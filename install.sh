#!/usr/bin/env bash
# install.sh - install and apply the xfce-workstation configuration.
#
# Safe by design:
#   * never runs as root (sudo is used only for pacman),
#   * never runs pacman -Sy/-Syu, never edits pacman.conf, never disables signature checks,
#   * snapshots every managed user path before changing anything,
#   * dry-run modifies nothing,
#   * re-running is idempotent (identical files are skipped, xfconf values are set, not appended).
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

PROFILE="default"          # minimal | default | full
INSTALL_PACKAGES=1
WITH_FLATHUB=0
DO_RESTORE=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Profiles (package selection):
  --minimal        essential packages only
  --default        essential + recommended packages (default)
  --full           default + interactive prompts for optional packages (never automatic)

Options:
  --dry-run        show everything that would happen; change nothing
  --no-packages    skip pacman/AUR; only apply user configuration
  --with-flathub   add the Flathub remote (user-level) and Flatpak overrides
  --restore        restore the pre-install state (see scripts/restore-backup.sh --help)
  --help           show this help

Run as your normal user inside the XFCE X11 session. sudo is requested only for pacman.
EOF
}

for arg in "$@"; do
  case "$arg" in
    --minimal)      PROFILE="minimal" ;;
    --default)      PROFILE="default" ;;
    --full)         PROFILE="full" ;;
    --dry-run)      DRY_RUN=1 ;;
    --no-packages)  INSTALL_PACKAGES=0 ;;
    --with-flathub) WITH_FLATHUB=1 ;;
    --restore)      DO_RESTORE=1 ;;
    -h|--help)      usage; exit 0 ;;
    *) die "unknown option: $arg (see --help)" ;;
  esac
done
export DRY_RUN

if (( DO_RESTORE )); then
  restore_args=(--baseline)
  (( DRY_RUN )) && restore_args+=(--dry-run)
  exec "$SCRIPT_DIR/scripts/restore-backup.sh" "${restore_args[@]}"
fi

if (( EUID == 0 )); then
  die "do not run install.sh as root. Run it as your user; sudo is requested only for pacman."
fi

log_step "Preflight"
detect_all
detect_network
if (( DRY_RUN )); then
  REPORT_FILE=""
else
  mkdir -p -- "$REPORT_DIR"
  REPORT_FILE="$REPORT_DIR/install-$(date +%Y%m%d-%H%M%S).txt"
  : > "$REPORT_FILE"
fi
export REPORT_FILE

log_info "distribution : $OS_PRETTY ($OS_ID)"
log_info "xfce         : ${XFCE_VERSION_DETECTED:-not installed yet}"
log_info "session      : type=$SESSION_TYPE desktop=${SESSION_DESKTOP:-none} x11=$SESSION_X11_OK"
log_info "gpu          : ${GPU_LINES:-none detected}"
log_info "nvidia driver: ${NVIDIA_DRIVER:-not detected (driver is never modified by this project)}"
log_info "cpu vendor   : $CPU_VENDOR"
log_info "free space   : $(( FREE_KIB_HOME / 1024 )) MiB on \$HOME"
log_info "network      : $( (( NET_OK )) && echo reachable || echo unreachable)"
log_info "aur helper   : ${AUR_HELPER:-none}"
log_info "profile      : $PROFILE  packages=$INSTALL_PACKAGES  flathub=$WITH_FLATHUB"

report_add INFO "distribution=$OS_ID xfce=${XFCE_VERSION_DETECTED:-none} x11=$SESSION_X11_OK profile=$PROFILE"

if (( IS_ARCH_COMPAT == 0 )); then
  if (( DRY_RUN )); then
    log_warn "not an Arch/CachyOS system; a real install would stop here"
  else
    die "this project targets CachyOS / Arch Linux. Detected: $OS_PRETTY"
  fi
  report_add WARN "non-Arch distribution detected: $OS_PRETTY"
fi
if (( IS_CACHYOS == 0 )) && (( IS_ARCH_COMPAT )); then
  report_add INFO "Arch-compatible (not CachyOS) - package names are the same for these components"
fi
if [[ -n "$XFCE_VERSION_DETECTED" && "$XFCE_VERSION_DETECTED" != 4.20* ]]; then
  log_warn "XFCE $XFCE_VERSION_DETECTED detected; this configuration is written for XFCE 4.20"
  report_add WARN "XFCE $XFCE_VERSION_DETECTED (configuration targets 4.20)"
fi
if (( SESSION_X11_OK == 0 )); then
  log_warn "no X11 session detected; user files will be written but live XFCE settings need an X11 XFCE session"
  report_add WARN "not in an X11 session: live xfconf/panel changes will be skipped"
fi
if (( HAS_NVIDIA )) && [[ -z "$NVIDIA_DRIVER" ]]; then
  report_add WARN "NVIDIA GPU present but nvidia-smi is not responding; check the proprietary driver (not modified here)"
fi
if (( FREE_KIB_HOME < 3 * 1024 * 1024 )); then
  if (( DRY_RUN )); then
    log_warn "less than 3 GiB free in \$HOME"
  else
    die "less than 3 GiB free in \$HOME; free space first"
  fi
fi
if (( INSTALL_PACKAGES )) && (( NET_OK == 0 )); then
  log_warn "network check failed; package installation and asset downloads will likely fail"
  report_add WARN "no connectivity to archlinux.org"
fi

log_step "Backup"
backup_snapshot "install"   # dry-run: only prints what would be saved

if (( INSTALL_PACKAGES )); then
  log_step "Packages"
  "$SCRIPT_DIR/scripts/install-packages.sh" --mode "$PROFILE" || report_add WARN "package step reported problems (see above)"
else
  report_add SKIP "packages (--no-packages)"
fi

log_step "Assets (themes, icons, cursor, fonts)"
"$SCRIPT_DIR/scripts/install-assets.sh" || report_add WARN "asset step reported problems (see above)"

log_step "User configuration"
for step in configure-xfce configure-gtk configure-fonts configure-panel configure-shortcuts \
            configure-terminal configure-fish configure-power configure-proxy; do
  "$SCRIPT_DIR/scripts/$step.sh" || report_add WARN "$step reported problems (see above)"
done

if (( WITH_FLATHUB )); then
  "$SCRIPT_DIR/scripts/configure-flatpak.sh" --with-flathub || report_add WARN "flatpak step reported problems"
else
  "$SCRIPT_DIR/scripts/configure-flatpak.sh" || report_add WARN "flatpak step reported problems"
fi

log_step "Validation"
"$SCRIPT_DIR/doctor.sh" --quiet || report_add WARN "doctor.sh reported failures (see docs/troubleshooting.md)"

log_step "Report"
if (( DRY_RUN )); then
  log_info "dry-run complete: nothing was modified"
else
  log_ok "report saved to $(tilde "$REPORT_FILE")"
  cat -- "$REPORT_FILE"
  cat <<EOF

Manual steps that this script deliberately does NOT perform:
  * Make fish your login shell:    chsh -s /usr/bin/fish    (asks for your password)
  * Enable system services (only if you use them):
        sudo systemctl enable --now NetworkManager bluetooth
  * Restart the panel and window manager, or log out and back in:
        xfce4-panel -r ; xfwm4 --replace &
  * Open Settings > Appearance and confirm the GTK theme, icon theme and cursor.
  * Backup for rollback: $(tilde "$WS_BACKUP_DIR")  (restore with ./install.sh --restore)
EOF
fi
