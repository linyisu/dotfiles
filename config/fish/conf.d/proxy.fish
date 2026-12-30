# Clash Verge Rev proxy helpers for interactive fish sessions.
# When TUN mode (Meta interface) is active, traffic is routed transparently by Clash rules
# (foreign via proxy, domestic direct), so HTTP_PROXY env vars should stay unset.

function __clash_detect_port
    for p in 7897 7900 7890
        if type -q ss; and ss -ltn 2>/dev/null | grep -qE ":$p\b"
            echo $p
            return 0
        end
    end
    return 1
end

function __clear_proxy_env
    set -e http_proxy
    set -e https_proxy
    set -e HTTP_PROXY
    set -e HTTPS_PROXY
    set -e all_proxy
    set -e ALL_PROXY
    set -e no_proxy
    set -e NO_PROXY
end

function proxy_on -a port
    if test -z "$port"
        set port (__clash_detect_port)
        if test -z "$port"
            set port 7897
        end
    end
    set -gx http_proxy "http://127.0.0.1:$port"
    set -gx https_proxy "http://127.0.0.1:$port"
    set -gx HTTP_PROXY $http_proxy
    set -gx HTTPS_PROXY $https_proxy
    set -gx all_proxy "http://127.0.0.1:$port"
    set -gx ALL_PROXY $all_proxy
    set -gx no_proxy "localhost,127.0.0.1,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,.cn,.edu.cn,jihulab.com"
    set -gx NO_PROXY $no_proxy
    echo "Env proxy enabled on 127.0.0.1:$port"
end

function proxy_off
    __clear_proxy_env
    echo "Env proxy disabled (TUN routing unaffected)"
end

function proxy_status
    if ip link show Meta >/dev/null 2>&1
        echo "TUN mode: ACTIVE (Meta interface - rule split: foreign->proxy, domestic->direct)"
    else
        echo "TUN mode: INACTIVE"
    end
    env | grep -Ei '^(http_proxy|https_proxy|all_proxy|no_proxy)=' || echo "Env proxy: UNSET"
    if type -q ss
        ss -ltn 2>/dev/null | grep -E ':(7897|7900|7890)\b' || true
    end
end

if status is-interactive
    if ip link show Meta >/dev/null 2>&1
        # TUN already handles split routing transparently; clear stale env vars
        __clear_proxy_env
    else if set -l active_port (__clash_detect_port)
        proxy_on $active_port >/dev/null
    else
        # No local proxy listening; clear stale env vars so network stays usable
        __clear_proxy_env
    end
end
