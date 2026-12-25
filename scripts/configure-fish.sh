#!/usr/bin/env bash
# scripts/configure-fish.sh - modular Fish configuration and Starship prompt.
# The existing ~/.config/fish is snapshotted (lib/backup.sh) before anything is written.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1; export DRY_RUN ;;
    -h|--help) echo "Usage: scripts/configure-fish.sh [--dry-run]"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done
ensure_backup

FISH_SRC="$CONFIG_SRC/fish"
FISH_DST="$HOME/.config/fish"

if ! have fish; then
  report_add WARN "fish is not installed; configuration deployed but inactive"
fi

log_step "Fish configuration"
if [[ -f "$FISH_DST/config.fish" ]] && ! cmp -s "$FISH_DST/config.fish" "$FISH_SRC/config.fish"; then
  log_info "existing config.fish is preserved in the snapshot: $(tilde "${WS_BACKUP_DIR:-$BACKUP_ROOT}")"
fi
deploy_file "$FISH_SRC/config.fish" "$FISH_DST/config.fish"
while IFS= read -r -d '' f; do
  rel="${f#"$FISH_SRC"/}"
  deploy_file "$f" "$FISH_DST/$rel"
done < <(find "$FISH_SRC/conf.d" "$FISH_SRC/functions" -type f -name '*.fish' -print0)

log_step "Starship prompt"
deploy_file "$CONFIG_SRC/starship/starship.toml" "$HOME/.config/starship.toml"
if ! have starship; then
  report_add WARN "starship is not installed; Fish will use its default prompt"
fi

log_step "Syntax check"
if have fish && (( DRY_RUN == 0 )); then
  bad=0
  while IFS= read -r -d '' f; do
    if ! fish --no-execute "$f" 2>/dev/null; then
      log_err "fish syntax error in $f"; bad=1
    fi
  done < <(find "$FISH_DST" -maxdepth 2 -type f -name '*.fish' -print0)
  if (( bad )); then report_add FAIL "fish syntax errors"; else report_add OK "fish syntax check passed"; fi
fi
report_add INFO "make fish your login shell with: chsh -s /usr/bin/fish (asks for your password; not run automatically)"
