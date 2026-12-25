# pacman and AUR shortcuts.
# Deliberately NO alias for full upgrades (-Syu) or removals: run those by hand after reading the news.
alias pacs='pacman -Ss'                          # search repositories
alias pacq='pacman -Qs'                          # search installed packages
alias paci='pacman -Si'                          # repository package info
alias pacli='pacman -Qi'                         # installed package info
alias pacin='sudo pacman -S --needed'            # install (never -Sy here)
alias pacown='pacman -Qo'                        # which package owns a file
alias pacfiles='pacman -Ql'                      # files of an installed package
alias pacorph='pacman -Qdtq'                     # list orphans (read-only)
alias pacnew='sudo find /etc -name "*.pacnew" -o -name "*.pacsave"'
alias pacupd='checkupdates'                      # list pending upgrades without changing the system
alias pacprev='paccache -dvk2'                   # preview old cache cleanup (dry run)
alias yays='yay -Ss'
alias yayi='yay -S --needed'
