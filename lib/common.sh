#!/usr/bin/env bash
# lib/common.sh - shared helpers for xfce-workstation.
# Sourced by install.sh and every script under scripts/. Never executed directly.
# shellcheck shell=bash
# shellcheck disable=SC2034  # these are globals consumed by the scripts that source this file

[[ -n "${_WS_COMMON_LOADED:-}" ]] && return 0
_WS_COMMON_LOADED=1

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_SRC="$REPO_ROOT/config"
PACKAGES_DIR="$REPO_ROOT/packages"
WS_NAME="xfce-workstation"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/$WS_NAME"
BACKUP_ROOT="$STATE_DIR/backups"
REPORT_DIR="$STATE_DIR/reports"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/$WS_NAME"
DRY_RUN="${DRY_RUN:-0}"
export DRY_RUN

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  _C_BOLD=$'\e[1m'; _C_OK=$'\e[32m'; _C_WARN=$'\e[33m'; _C_ERR=$'\e[31m'; _C_INFO=$'\e[36m'; _C_OFF=$'\e[0m'
else
  _C_BOLD=""; _C_OK=""; _C_WARN=""; _C_ERR=""; _C_INFO=""; _C_OFF=""
fi

log_info() { printf '%s  -%s %s\n' "$_C_INFO" "$_C_OFF" "$*"; }
log_ok()   { printf '%s  ok%s %s\n' "$_C_OK" "$_C_OFF" "$*"; }
log_warn() { printf '%s  !!%s %s\n' "$_C_WARN" "$_C_OFF" "$*" >&2; }
log_err()  { printf '%s  xx%s %s\n' "$_C_ERR" "$_C_OFF" "$*" >&2; }
log_step() { printf '\n%s== %s ==%s\n' "$_C_BOLD" "$*" "$_C_OFF"; }
die()      { log_err "$*"; exit 1; }

# tilde PATH -> prints PATH with $HOME replaced by ~
tilde() { printf '%s' "${1/#$HOME/~}"; }

have() { command -v "$1" >/dev/null 2>&1; }

# report_add STATUS MESSAGE - appended to the run report (ignored during dry-run)
REPORT_FILE="${REPORT_FILE:-}"
report_add() {
  local status="$1"; shift
  local line
  line="$(printf '%-6s %s' "[$status]" "$*")"
  if (( DRY_RUN == 0 )) && [[ -n "$REPORT_FILE" ]]; then
    printf '%s\n' "$line" >> "$REPORT_FILE"
  fi
  case "$status" in
    WARN|FAIL) log_warn "$*" ;;
  esac
}

# run CMD... - executes unless DRY_RUN=1, in which case it only prints the command
run() {
  if (( DRY_RUN )); then
    log_info "[dry-run] $*"
    return 0
  fi
  "$@"
}

# confirm "question" - default NO. Returns 1 in dry-run and without a terminal.
confirm() {
  local prompt="$1" reply=""
  if (( DRY_RUN )); then
    return 1
  fi
  if [[ -r /dev/tty ]] && read -r -p "  ?? $prompt [y/N] " reply </dev/tty; then
    [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]
  else
    return 1
  fi
}

# record_change PATH - remembers files written by this run (used by restore)
record_change() {
  if [[ -n "${WS_BACKUP_DIR:-}" ]] && (( DRY_RUN == 0 )); then
    printf '%s\n' "$1" >> "$WS_BACKUP_DIR/changes.log"
  fi
}

# deploy_file SRC DEST - copy a repo file into place. Idempotent: identical files are left alone.
deploy_file() {
  local src="$1" dest="$2" tmp mode=644
  if [[ -f "$dest" ]] && cmp -s -- "$src" "$dest"; then
    log_info "unchanged  $(tilde "$dest")"
    return 0
  fi
  if (( DRY_RUN )); then
    log_info "[dry-run] would write $(tilde "$dest")"
    return 0
  fi
  [[ -x "$src" ]] && mode=755
  mkdir -p -- "$(dirname -- "$dest")"
  tmp="$(mktemp "$dest.XXXXXX")"
  cp -- "$src" "$tmp"
  chmod "$mode" -- "$tmp"
  mv -f -- "$tmp" "$dest"
  record_change "$dest"
  log_ok "wrote      $(tilde "$dest")"
}

# deploy_rendered SRC DEST - like deploy_file, but replaces __HOME__ with $HOME first
deploy_rendered() {
  local src="$1" dest="$2" tmp
  tmp="$(mktemp)"
  sed -e "s|__HOME__|$HOME|g" "$src" > "$tmp"
  deploy_file "$tmp" "$dest"
  rm -f -- "$tmp"
}

# ensure_backup - take a snapshot if this process has none yet (standalone script runs)
ensure_backup() {
  if (( DRY_RUN == 0 )) && [[ -z "${WS_BACKUP_DIR:-}" ]]; then
    backup_snapshot "auto"
  fi
}

# Load the helper libraries
# shellcheck source=lib/backup.sh
source "$REPO_ROOT/lib/backup.sh"
# shellcheck source=lib/xfconf.sh
source "$REPO_ROOT/lib/xfconf.sh"
# shellcheck source=lib/detect.sh
source "$REPO_ROOT/lib/detect.sh"
