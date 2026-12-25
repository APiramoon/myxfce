# pacman and AUR shortcuts.
# Deliberately NO alias for full upgrades (-Syu) or removals: run those by hand after reading the news.
status is-interactive; or return

abbr -a pacs     'pacman -Ss'                      # search repositories
abbr -a pacq     'pacman -Qs'                      # search installed packages
abbr -a paci     'pacman -Si'                      # repository package info
abbr -a pacli    'pacman -Qi'                      # installed package info
abbr -a pacin    'sudo pacman -S --needed'         # install (never -Sy here)
abbr -a pacown   'pacman -Qo'                      # which package owns a file
abbr -a pacfiles 'pacman -Ql'                      # files of an installed package
abbr -a pacorph  'pacman -Qdtq'                    # list orphans (read-only)
abbr -a pacnew   'sudo find /etc -name "*.pacnew" -o -name "*.pacsave"'
abbr -a pacupd   'checkupdates'                    # list pending upgrades without changing the system
abbr -a pacprev  'paccache -dvk2'                  # preview old cache cleanup (dry run)
abbr -a yays     'yay -Ss'
abbr -a yayi     'yay -S --needed'
