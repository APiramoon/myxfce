# Phone-tethering proxy: only active when the state file says "on" (set by `xfce-proxy on`).
# Never enabled by default. Nothing here touches NetworkManager.
set -l _ws_state_home $HOME/.local/state
if set -q XDG_STATE_HOME
    set _ws_state_home $XDG_STATE_HOME
end
set -l _ws_state_file $_ws_state_home/xfce-workstation/proxy.state

if test -r $_ws_state_file
    read -l _ws_proxy_state < $_ws_state_file
    if test "$_ws_proxy_state" = on
        set -gx HTTP_PROXY http://10.150.143.158:8080
        set -gx HTTPS_PROXY http://10.150.143.158:8080
        set -gx http_proxy http://10.150.143.158:8080
        set -gx https_proxy http://10.150.143.158:8080
        set -gx ALL_PROXY socks5h://10.150.143.158:1080
        set -gx all_proxy socks5h://10.150.143.158:1080
        set -gx NO_PROXY localhost,127.0.0.1,::1
        set -gx no_proxy localhost,127.0.0.1,::1
    end
end
set -e _ws_state_home _ws_state_file _ws_proxy_state
