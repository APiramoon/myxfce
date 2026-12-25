#!/usr/bin/env bash
# shellcheck disable=SC2015  # 'cmd && report_add OK || report_add WARN' is intentional
# scripts/install-packages.sh - install packages with pacman (and AUR packages with your helper).
#
# Rules:
#   * never runs pacman -Sy / -Syu, never edits pacman.conf, never disables signature checks,
#   * installs only what is missing (pacman -S --needed),
#   * AUR packages (prefixed "aur:" in packages/*.txt) are never installed silently,
#   * optional packages are installed one by one, only after you answer yes.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

MODE="default"
usage() {
  cat <<'EOF'
Usage: scripts/install-packages.sh [--mode minimal|default|full] [--dry-run]
  minimal  essential.txt
  default  essential.txt + recommended.txt
  full     default + optional.txt (asked one by one)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)     MODE="${2:-}"; shift ;;
    --mode=*)   MODE="${1#*=}" ;;
    --dry-run)  DRY_RUN=1; export DRY_RUN ;;
    -h|--help)  usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done

case "$MODE" in minimal|default|full) ;; *) die "invalid mode: $MODE" ;; esac
(( EUID == 0 )) && die "do not run as root; sudo is called only for pacman"
if ! have pacman; then
  if (( DRY_RUN )); then
    log_warn "pacman not found (not an Arch system): dry-run shows the package plan only"
    report_add WARN "pacman not available; package plan not checked"
    exit 0
  fi
  die "pacman not found: this project requires an Arch-based system"
fi

read_list() {
  [[ -f "$1" ]] || { log_err "missing $1"; return 1; }
  sed -e 's/[[:space:]]*#.*$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$1"
}

REPO_PKGS=(); AUR_PKGS=(); OPTIONAL_PKGS=()
add_entries() {
  local entry
  while IFS= read -r entry; do
    if [[ "$entry" == aur:* ]]; then
      AUR_PKGS+=("${entry#aur:}")
    else
      REPO_PKGS+=("$entry")
    fi
  done < <(read_list "$1")
}

add_entries "$PACKAGES_DIR/essential.txt"
if [[ "$MODE" != minimal ]]; then
  add_entries "$PACKAGES_DIR/recommended.txt"
fi
if [[ "$MODE" == full ]]; then
  while IFS= read -r entry; do
    OPTIONAL_PKGS+=("$entry")
  done < <(read_list "$PACKAGES_DIR/optional.txt")
fi

# Deduplicate while keeping order
dedupe() { awk '!seen[$0]++'; }
mapfile -t REPO_PKGS < <(printf '%s\n' "${REPO_PKGS[@]}" | dedupe)
mapfile -t AUR_PKGS < <(printf '%s\n' "${AUR_PKGS[@]:-}" | sed '/^$/d' | dedupe)

log_info "repository packages listed: ${#REPO_PKGS[@]}  AUR packages listed: ${#AUR_PKGS[@]}"

# 1. Repository packages
TO_INSTALL=(); NOT_FOUND=()
for pkg in "${REPO_PKGS[@]}"; do
  if pkg_installed "$pkg"; then
    continue
  fi
  if pkg_in_repos "$pkg"; then
    TO_INSTALL+=("$pkg")
  else
    NOT_FOUND+=("$pkg")
  fi
done

for pkg in "${NOT_FOUND[@]}"; do
  log_warn "not found in enabled repositories: $pkg (check the package name or your mirror list)"
  report_add WARN "package not found in repositories: $pkg"
done

if (( ${#TO_INSTALL[@]} )); then
  log_info "missing repository packages: ${TO_INSTALL[*]}"
  if (( DRY_RUN )); then
    log_info "[dry-run] sudo pacman -S --needed ${TO_INSTALL[*]}"
    report_add INFO "would install ${#TO_INSTALL[@]} repository packages"
  else
    log_info "asking sudo for pacman (you will also see pacman's own confirmation)"
    sudo -v
    if sudo pacman -S --needed -- "${TO_INSTALL[@]}"; then
      report_add OK "installed ${#TO_INSTALL[@]} repository packages"
    else
      report_add FAIL "pacman did not install all packages; re-run after fixing the error"
      log_err "pacman reported an error. Common causes: stale package database (run 'sudo pacman -Syu' yourself after reviewing the Arch news), mirror problems, or a conflicting package."
    fi
  fi
else
  log_ok "all repository packages are already installed"
  report_add OK "repository packages already installed"
fi

# 2. AUR packages (only with a helper, one confirmation per package)
for pkg in "${AUR_PKGS[@]}"; do
  pkg_installed "$pkg" && continue
  if [[ -z "$(command -v yay || command -v paru || true)" ]]; then
    log_warn "AUR package not installed and no AUR helper found: $pkg"
    report_add WARN "AUR package not installed (no helper): $pkg"
    continue
  fi
  helper="$(command -v yay >/dev/null 2>&1 && echo yay || echo paru)"
  if confirm "Install AUR package '$pkg' with $helper? (AUR packages are built from source by their maintainers)"; then
    if (( DRY_RUN )); then
      log_info "[dry-run] $helper -S --needed $pkg"
    else
      "$helper" -S --needed -- "$pkg" && report_add OK "AUR installed: $pkg" || report_add WARN "AUR install failed: $pkg"
    fi
  else
    report_add SKIP "AUR package declined: $pkg"
  fi
done

# 3. Optional packages (only with --mode full, one question each)
for entry in "${OPTIONAL_PKGS[@]}"; do
  if [[ "$entry" == aur:* ]]; then
    pkg="${entry#aur:}"
    pkg_installed "$pkg" && continue
    helper="$(command -v yay >/dev/null 2>&1 && echo yay || { command -v paru >/dev/null 2>&1 && echo paru || echo none; })"
    if [[ "$helper" == none ]]; then
      report_add WARN "optional AUR package not installed (no helper): $pkg"
      continue
    fi
    if confirm "Install optional AUR package '$pkg' with $helper?"; then
      if (( DRY_RUN )); then
        log_info "[dry-run] $helper -S --needed $pkg"
      else
        "$helper" -S --needed -- "$pkg" && report_add OK "optional AUR installed: $pkg" || report_add WARN "optional AUR install failed: $pkg"
      fi
    else
      report_add SKIP "optional AUR declined: $pkg"
    fi
    continue
  fi
  pkg="$entry"
  pkg_installed "$pkg" && continue
  if confirm "Install optional package '$pkg'?"; then
    if (( DRY_RUN )); then
      log_info "[dry-run] sudo pacman -S --needed $pkg"
    else
      sudo pacman -S --needed -- "$pkg" && report_add OK "optional installed: $pkg" || report_add WARN "optional install failed: $pkg"
    fi
  else
    report_add SKIP "optional declined: $pkg"
  fi
done

log_info "Package installation never runs a full system upgrade. Upgrade manually: sudo pacman -Syu"
