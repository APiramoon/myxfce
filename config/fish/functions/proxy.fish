# proxy [on|off|status|toggle] - phone-tethering proxy (see xfce-proxy --help)
function proxy --description "Toggle the phone-tethering proxy"
    command xfce-proxy $argv
end
