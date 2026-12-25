#!/usr/bin/env bash
# lib/backup.sh - snapshot and restore of every user-level path this project may touch.
# Sourced via lib/common.sh.
# shellcheck shell=bash
# shellcheck disable=SC2034  # these are globals consumed by the scripts that source this file

# Paths (relative to $HOME) that the project manages. Each one is snapshotted before any
# change. Restore replaces each root with its snapshot, or removes it if it did not exist.
# Personal data (Documents, Pictures, wallpapers, ~/.local/share/fonts other than Vazirmatn,
# application data) is deliberately NOT in this list.
MANAGED_ROOTS=(
  ".config/xfce4"
  ".config/Thunar"
  ".config/gtk-3.0"
  ".config/gtk-4.0"
  ".config/zsh"
  ".config/fontconfig"
  ".config/kitty"
  ".config/starship.toml"
  ".zshrc"
  ".config/xdg-desktop-portal"
  ".icons/default"
  ".local/share/themes/Nordic"
  ".local/share/icons/phinger-cursors-dark"
  ".local/share/icons/phinger-cursors-light"
  ".local/share/fonts/Vazirmatn"
  ".local/share/applications/xfce-workstation-proxy-on.desktop"
  ".local/share/applications/xfce-workstation-proxy-off.desktop"
  ".local/share/applications/xfce-workstation-proxy-status.desktop"
  ".local/bin/xfce-proxy"
)

# backup_snapshot LABEL - create a timestamped snapshot and export WS_BACKUP_DIR.
# The first snapshot ever taken is linked as "baseline" (the pre-install state).
backup_snapshot() {
  local label="${1:-manual}" ts dir rel abs
  if (( DRY_RUN )); then
    log_info "[dry-run] would snapshot ${#MANAGED_ROOTS[@]} managed paths to $(tilde "$BACKUP_ROOT")/<timestamp>-$label"
    return 0
  fi
  ts="$(date +%Y%m%d-%H%M%S)"
  mkdir -p -- "$BACKUP_ROOT"
  # Claim a fresh directory atomically. Two snapshots in the same second with the same label
  # must never share a directory: that would overwrite an existing snapshot (including baseline).
  local n=1
  dir="$BACKUP_ROOT/$ts-$label"
  until mkdir -- "$dir" 2>/dev/null; do
    n=$((n + 1))
    dir="$BACKUP_ROOT/$ts-$label-$n"
  done
  mkdir -p -- "$dir/tree"
  chmod 700 -- "$STATE_DIR" "$BACKUP_ROOT" "$dir" 2>/dev/null || true
  : > "$dir/roots.tsv"
  : > "$dir/changes.log"
  for rel in "${MANAGED_ROOTS[@]}"; do
    abs="$HOME/$rel"
    if [[ -e "$abs" || -L "$abs" ]]; then
      mkdir -p -- "$dir/tree/$(dirname -- "$rel")"
      cp -a -- "$abs" "$dir/tree/$rel"
      printf '%s\tyes\n' "$rel" >> "$dir/roots.tsv"
    else
      printf '%s\tno\n' "$rel" >> "$dir/roots.tsv"
    fi
  done
  {
    echo "created:  $(date -Is)"
    echo "label:    $label"
    echo "host:     $(uname -n)"
    echo "user:     $(id -un)"
    echo "xfce:     ${XFCE_VERSION_DETECTED:-unknown}"
  } > "$dir/meta.txt"
  ln -sfn -- "$dir" "$BACKUP_ROOT/latest"
  [[ -e "$BACKUP_ROOT/baseline" ]] || ln -sfn -- "$dir" "$BACKUP_ROOT/baseline"
  WS_BACKUP_DIR="$dir"
  export WS_BACKUP_DIR
  log_ok "snapshot   $(tilde "$dir")"
  report_add OK "snapshot of managed config: $dir"
}

# restore_snapshot DIR - return managed roots to the state recorded in DIR.
restore_snapshot() {
  local dir="$1" rel existed abs
  [[ -f "$dir/roots.tsv" ]] || die "not a backup directory: $dir"
  while IFS=$'\t' read -r rel existed; do
    [[ -n "$rel" ]] || continue
    if [[ "$rel" == /* || "$rel" == *..* ]]; then
      die "unsafe path in manifest: $rel"
    fi
    abs="$HOME/$rel"
    if (( DRY_RUN )); then
      log_info "[dry-run] restore $(tilde "$abs") (existed before install: $existed)"
      continue
    fi
    rm -rf -- "$abs"
    if [[ "$existed" == yes ]]; then
      mkdir -p -- "$(dirname -- "$abs")"
      cp -a -- "$dir/tree/$rel" "$abs"
      log_ok "restored   $(tilde "$abs")"
    else
      log_ok "removed    $(tilde "$abs") (created by install)"
    fi
  done < "$dir/roots.tsv"
}
