# Environment variables and PATH. Safe for non-interactive shells.

set -gx EDITOR nano
set -gx VISUAL nano
set -gx PAGER less
set -gx LESS -FRX

# Per-user binaries (including the proxy toggle), without duplicating entries on re-source.
if test -d $HOME/.local/bin; and not contains -- $HOME/.local/bin $PATH
    set -gx PATH $HOME/.local/bin $PATH
end
