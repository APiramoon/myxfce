# Syntax highlighting and autosuggestion colours: restrained palette matching the desktop.
# These must be set before the plugins are sourced (see 90-plugins.zsh).
typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[command]='fg=#4cc9f0'
ZSH_HIGHLIGHT_STYLES[alias]='fg=#4cc9f0'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=#7fdcf7'
ZSH_HIGHLIGHT_STYLES[function]='fg=#7fdcf7'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#e27c8e'
ZSH_HIGHLIGHT_STYLES[path]='fg=#e5e9f0,underline'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#9fd39a'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#9fd39a'
ZSH_HIGHLIGHT_STYLES[comment]='fg=#6b7385'
ZSH_HIGHLIGHT_STYLES[redirection]='fg=#a78bfa'
ZSH_HIGHLIGHT_STYLES[commandseparator]='fg=#a78bfa'
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6b7385'
