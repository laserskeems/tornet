IFS= read -d '' -r rand_string < <(
    set +o errexit
    stdbuf -i0 -o0 tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32
    declare -a status=( "${PIPESTATUS[@]}" )
    set -o errexit
    if [ "${status[0]}" = '141' ]; then
        status[0]='0'
    fi
    for ecode in "${status[@]}"; do
        # shellcheck disable=SC2086
        if [ $ecode -ne 0 ]; then
            exit 0
        fi
    done

    printf '\0'
)

user="${rand_string:0:16}"
pass="${rand_string:16:16}"

export HTTPS_PROXY="http://${user}:${pass}@${TORNET_CONFIG_IP_HOST}:9111"
export http_proxy="$HTTPS_PROXY"
export ALL_PROXY="socks5h://${user}:${pass}@${TORNET_CONFIG_IP_HOST}:9050"
export NO_PROXY="10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,fc00::/7,${HOSTNAME%-tornet}"