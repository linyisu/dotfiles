# Clash Verge Rev proxy helpers for interactive fish sessions.
# Auto-enables only when local port 7897 is listening so fresh installs stay usable.

function proxy_on
    set -gx http_proxy http://127.0.0.1:7897
    set -gx https_proxy http://127.0.0.1:7897
    set -gx HTTP_PROXY $http_proxy
    set -gx HTTPS_PROXY $https_proxy
    set -gx all_proxy http://127.0.0.1:7897
    set -gx ALL_PROXY $all_proxy
    set -gx no_proxy localhost,127.0.0.1,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,.edu.cn
    set -gx NO_PROXY $no_proxy
end

function proxy_off
    set -e http_proxy
    set -e https_proxy
    set -e HTTP_PROXY
    set -e HTTPS_PROXY
    set -e all_proxy
    set -e ALL_PROXY
    set -e no_proxy
    set -e NO_PROXY
    echo "Proxy disabled"
end

function proxy_status
    env | grep -Ei '^(http_proxy|https_proxy|all_proxy|no_proxy)=' || true
    ss -ltn 2>/dev/null | grep -E ':7897\b' || true
end

if status is-interactive; and type -q ss; and ss -ltn 2>/dev/null | grep -qE ':7897\b'
    proxy_on
end
