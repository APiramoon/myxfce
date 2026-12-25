# System maintenance and diagnostics (read-only by default).
status is-interactive; or return

abbr -a failed   'systemctl --failed'
abbr -a jerr     'journalctl -p err -b --no-pager'
abbr -a jwarn    'journalctl -p warning -b --no-pager'
abbr -a jboot    'journalctl -b --no-pager'
abbr -a disk     'df -hT -x tmpfs -x devtmpfs -x squashfs'
abbr -a dirsize  'du -sh'
abbr -a sysinfo  'fastfetch'
abbr -a gpu      'nvidia-smi'
abbr -a temps    'sensors'
abbr -a svc      'systemctl'
abbr -a usvc     'systemctl --user'
