# ~/.config/zsh/xfce-workstation.zsh - managed by xfce-workstation.
# Sourced from the marker block at the end of ~/.zshrc. Loads conf.d/ in order, then sets up
# autoloaded functions. Personal settings belong in ~/.zshrc above the marker block, or in
# ~/.config/zsh/conf.d/99-local.zsh (not managed, and not overwritten by the installer).

_ws_zdir="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"

for _ws_f in "$_ws_zdir"/conf.d/*.zsh(N); do
  source "$_ws_f"
done
unset _ws_f
