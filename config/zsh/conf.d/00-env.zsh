# Environment variables and PATH.
export EDITOR=nano VISUAL=nano PAGER=less LESS=-FRX

# Per-user binaries (including the proxy toggle), without duplicate entries.
typeset -U path PATH
if [[ -d $HOME/.local/bin ]]; then
  path=("$HOME/.local/bin" $path)
fi
