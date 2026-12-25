#!/usr/bin/env bash
# scripts/configure-zsh.sh - zsh configuration (user level) and Starship prompt.
#   * Managed files go to ~/.config/zsh/ (conf.d/, functions/, xfce-workstation.zsh).
#   * ~/.zshrc is never replaced. A marker block that sources the managed loader is appended once,
#     after your own content. Re-runs leave the block alone.
# Everything touched is snapshotted first (lib/backup.sh).
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-zsh.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

ZSH_SRC="$CONFIG_SRC/zsh"
ZSH_DST="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
ZSHRC="$HOME/.zshrc"
BLOCK_FILE="$ZSH_SRC/zshrc-block.zsh"
BLOCK_MARK="# >>> xfce-workstation >>>"

if ! have zsh; then
  report_add WARN "zsh is not installed; configuration deployed but inactive"
fi

log_step "zsh configuration"
deploy_file "$ZSH_SRC/xfce-workstation.zsh" "$ZSH_DST/xfce-workstation.zsh"
while IFS= read -r -d '' f; do
  rel="${f#"$ZSH_SRC"/}"
  deploy_file "$f" "$ZSH_DST/$rel"
done < <(find "$ZSH_SRC/conf.d" "$ZSH_SRC/functions" -type f -print0)

log_step "zsh startup file (~/.zshrc)"
tmp="$(mktemp)"
if [[ -f "$ZSHRC" ]]; then
  cp -- "$ZSHRC" "$tmp"
fi
if ! grep -qF -- "$BLOCK_MARK" "$tmp"; then
  if [[ -s "$tmp" ]]; then
    printf '\n' >> "$tmp"
  fi
  cat -- "$BLOCK_FILE" >> "$tmp"
  log_info "adding the xfce-workstation block to $(tilde "$ZSHRC") (your existing lines are kept)"
fi
deploy_file "$tmp" "$ZSHRC"
rm -f -- "$tmp"

log_step "Starship prompt"
deploy_file "$CONFIG_SRC/starship/starship.toml" "$HOME/.config/starship.toml"
if ! have starship; then
  report_add WARN "starship is not installed; zsh will use its default prompt"
fi

log_step "Syntax check"
if have zsh && (( DRY_RUN == 0 )); then
  bad=0
  # Check the files this project ships (not any personal files that may sit next to them).
  while IFS= read -r -d '' f; do
    if ! zsh -n "$f" 2>/dev/null; then
      log_err "zsh syntax error in $f"
      bad=1
    fi
  done < <(find "$ZSH_SRC" -type f -print0)
  if ! zsh -n "$BLOCK_FILE" 2>/dev/null; then bad=1; fi
  if (( bad )); then
    report_add FAIL "zsh syntax errors"
  else
    report_add OK "zsh syntax check passed"
  fi
fi
report_add INFO "make zsh your login shell with: chsh -s /usr/bin/zsh (asks for your password; not run automatically)"
