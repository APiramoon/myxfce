# Plugins from the Arch packages zsh-autosuggestions and zsh-syntax-highlighting.
# Missing plugins are skipped silently. Syntax highlighting must be sourced last.
_ws_plugins=/usr/share/zsh/plugins
if [[ -r $_ws_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source "$_ws_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi
if [[ -r $_ws_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source "$_ws_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
unset _ws_plugins
