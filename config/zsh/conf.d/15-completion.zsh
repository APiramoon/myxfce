# Completion: cached compinit, case-insensitive matching, arrow-key menu selection.
autoload -Uz compinit
_ws_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
mkdir -p -- "$_ws_cache" 2>/dev/null
compinit -d "$_ws_cache/zcompdump"
unset _ws_cache

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
