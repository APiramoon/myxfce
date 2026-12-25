# Core aliases and navigation shortcuts.
if (( $+commands[eza] )); then
  alias ls='eza --group-directories-first --icons=auto'
  alias ll='eza -lh --group-directories-first --git --icons=auto'
  alias la='eza -lah --group-directories-first --git --icons=auto'
  alias lt='eza --tree --level=2 --icons=auto'
else
  alias ll='ls -lh --color=auto'
  alias la='ls -lah --color=auto'
fi

if (( $+commands[bat] )); then
  alias bcat='bat --paging=never'
fi

alias grep='grep --color=auto'
alias df='df -h'
alias du='du -h'
alias free='free -h'

alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
