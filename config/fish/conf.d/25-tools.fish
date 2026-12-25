# Optional CLI integrations. Each one is skipped silently when the tool is missing.
# Autosuggestions and syntax highlighting are built into fish itself (no plugin manager needed).
status is-interactive; or return

if command -q zoxide
    zoxide init fish | source
end

if command -q fzf
    # fzf >= 0.48 provides key bindings (Ctrl+T files, Ctrl+R history, Alt+C directories)
    fzf --fish 2>/dev/null | source
end

if command -q bat
    set -gx BAT_THEME ansi
end
