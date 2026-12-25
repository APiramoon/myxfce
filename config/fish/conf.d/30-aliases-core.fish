# Core aliases and navigation shortcuts.
status is-interactive; or return

if command -q eza
    alias ls 'eza --group-directories-first --icons=auto'
    alias ll 'eza -lh --group-directories-first --git --icons=auto'
    alias la 'eza -lah --group-directories-first --git --icons=auto'
    alias lt 'eza --tree --level=2 --icons=auto'
else
    alias ll 'ls -lh --color=auto'
    alias la 'ls -lah --color=auto'
end

if command -q bat
    alias bcat 'bat --paging=never'
end

alias grep 'grep --color=auto'
alias df 'df -h'
alias du 'du -h'
alias free 'free -h'

abbr -a .. 'cd ..'
abbr -a ... 'cd ../..'
abbr -a .... 'cd ../../..'
abbr -a - 'cd -'
