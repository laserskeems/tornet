# Copyright (C) 2026 laserskeems
# 
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program; if not, see
# <https://www.gnu.org/licenses/>.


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

NO_PROXY="127.0.0.0/8,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,fc00::/7,localhost,ip6-localhost,ip6-loopback,${TORNET_CONFIG_IP_HOST},${TORNET_CONFIG_IP6_HOST},${TORNET_CONFIG_IP_NS},${TORNET_CONFIG_IP6_NS},${TORNET_HOST_HOSTNAME},${TORNET_NS_HOSTNAME}"
mapfile -t no_proxy_outbound < /run/tornet/noproxy_outbound
no_proxy_add="${no_proxy_outbound[*]}"
no_proxy_add="${no_proxy_add// /,}"
NO_PROXY="${NO_PROXY},${no_proxy_add}"
export NO_PROXY
