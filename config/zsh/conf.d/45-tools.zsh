# Optional CLI integrations. Each one is skipped silently when the tool is missing.
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

if (( $+commands[fzf] )) && fzf --zsh >/dev/null 2>&1; then
  # fzf >= 0.48 provides key bindings (Ctrl+T files, Ctrl+R history, Alt+C directories)
  source <(fzf --zsh)
fi

if (( $+commands[bat] )); then
  export BAT_THEME=ansi
fi
