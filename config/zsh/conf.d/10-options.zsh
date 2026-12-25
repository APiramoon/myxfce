# Shell behaviour and history.
setopt AUTO_CD INTERACTIVE_COMMENTS NO_BEEP PROMPT_SUBST
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS SHARE_HISTORY EXTENDED_HISTORY

HISTSIZE=50000
SAVEHIST=50000
_ws_state="${XDG_STATE_HOME:-$HOME/.local/state}/zsh"
mkdir -p -- "$_ws_state" 2>/dev/null
HISTFILE="$_ws_state/history"
unset _ws_state
