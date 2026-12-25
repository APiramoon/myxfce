# Phone-tethering proxy: applied only while the runtime state file says "on" (set by `xfce-proxy on`).
# Never enabled by default. The state lives in $XDG_RUNTIME_DIR and is gone after logout or reboot.
# The endpoints MUST match HTTP_PROXY_URL / SOCKS_PROXY_URL in config/bin/xfce-proxy
# (tests/run-tests.sh checks this). Nothing here touches NetworkManager.
#
# _ws_proxy_sync is also called by the `proxy` function, so `proxy on` applies to this shell at once.
# Only variables that still hold our exact values are changed, so a proxy you set yourself survives.
_ws_proxy_sync() {
  local state="${XDG_RUNTIME_DIR:-/tmp/xfce-workstation-$UID}/xfce-workstation/proxy.state"
  local http="http://10.150.143.158:8080" socks="socks5h://10.150.143.158:1080"
  local np="localhost,127.0.0.1,::1" v

  if [[ -r $state && "$(<$state)" == on ]]; then
    export HTTP_PROXY="$http" HTTPS_PROXY="$http" http_proxy="$http" https_proxy="$http"
    export ALL_PROXY="$socks" all_proxy="$socks" NO_PROXY="$np" no_proxy="$np"
  else
    for v in HTTP_PROXY HTTPS_PROXY http_proxy https_proxy; do
      [[ ${(P)v} == "$http" ]] && unset "$v"
    done
    for v in ALL_PROXY all_proxy; do
      [[ ${(P)v} == "$socks" ]] && unset "$v"
    done
    for v in NO_PROXY no_proxy; do
      [[ ${(P)v} == "$np" ]] && unset "$v"
    done
  fi
}
_ws_proxy_sync
