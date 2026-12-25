# Network diagnostics. NetworkManager (nmcli) and iproute2 (ip, ss) are the only tools used.
status is-interactive; or return

abbr -a ips      'ip -br addr'
abbr -a iproute  'ip route'
abbr -a ports    'ss -tulpn'
abbr -a dnsinfo  'resolvectl status'
abbr -a nmstat   'nmcli general status'
abbr -a nmdev    'nmcli device status'
abbr -a wifis    'nmcli device wifi list'
abbr -a netcheck 'ping -c 3 archlinux.org'
abbr -a pubip    'curl -fsS https://ifconfig.me; echo'
abbr -a bt       'bluetoothctl'
