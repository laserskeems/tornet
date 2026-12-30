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

hash openssl
# $1 = output variable
hash_identifier() {
	local -n outptr=$1
	shift

	outptr="$(printf '%s' "$@" | openssl dgst -sha256 -r)"
	outptr="${outptr%% *}"
}

hash_ifname() {
	local -n outptr=$1
	hash_identifier "$@"
	outptr="if_0x${outptr}"
}

# $1 = assoc array
make_vmap() {
	local -n x=$1
	local k

	printf 'vmap { '
	first=1
	for k in "${!x[@]}"; do
		v="${x["$k"]}"

		if [ $first -ne 0 ]; then
			first=0
		else
			printf ', '
		fi

		printf '%s : %s' "$k" "$v"
	done
	printf ' }'
}

do_fwd_vm() {
	local direction="$1"
	local -A vm=()

	local -A if_union=()
	local k
	for k in "${!TORNET_CONFIG_FIREWALL_ALLOW_INBOUND_IF[@]}" "${!TORNET_CONFIG_FIREWALL_ALLOW_OUTBOUND_IF[@]}"; do
		if_union["$k"]=1
	done

	if [ "${#if_union[@]}" -eq 0 ]; then
		return 0
	fi

	local ifdir=''
	case "$direction" in
	('inbound') ifdir='iifname' ;;
	('outbound') ifdir='oifname' ;;
	esac

	for ifname in "${!if_union[@]}"; do
		local ifname_hash=''
		hash_ifname ifname_hash "$ifname"
		vm["${ifname}"]="jump fwd-${ifname_hash}-${direction}"
	done
	printf "%s" "${ifdir} "
	make_vmap vm
	printf '\n'
}

nft -f - << EOF
table inet tornet
delete table inet tornet
table inet tornet {
	set no-tproxy-inbound-ipv4 {
		type ipv4_addr
		flags interval
		auto-merge
	}
	set no-tproxy-inbound-ipv6 {
		type ipv6_addr
		flags interval
		auto-merge
	}
	set no-tproxy-outbound-ipv4 {
		type ipv4_addr
		flags interval
		auto-merge
	}
	set no-tproxy-outbound-ipv6 {
		type ipv6_addr
		flags interval
		auto-merge
	}
}
add element inet tornet no-tproxy-outbound-ipv4 { 127.0.0.0/8, ${TORNET_CONFIG_IP_HOST}${TORNET_CONFIG_IP_NETMASK} }
add element inet tornet no-tproxy-outbound-ipv6 { ::1/128, ${TORNET_CONFIG_IP6_HOST}${TORNET_CONFIG_IP6_NETMASK} }
$(

# TODO: fix this spaghetti ass code
# I've been hacking away at this all night and I really can't be fucked to fix it.
# Alot of cutting and pasting different sections was involved.
# At least it works!
# But yeah.  Super unreadable an inefficient.  I wonder how much memory allocating a bunch of chains takes up.
#
# For future self: I thought that making things easy to insert at runtime was a good idea.
# but I think we should aggressively optimize rules.
# since we optimize things with VMAPs, those are not easily user-configurable with simple nft commands. (e.g. adding a new interface).
# and I'm not going to stop using VMAPs.  They are nice :)
do_pres() {
	local direction="$1"
	local -n x=$2

	local -A if_union=()
	local k
	for k in "${!TORNET_CONFIG_FIREWALL_ALLOW_INBOUND_IF[@]}" "${!TORNET_CONFIG_FIREWALL_ALLOW_OUTBOUND_IF[@]}"; do
		if_union["$k"]=1
	done

	local addr_match_direction
	case "$direction" in
	('inbound')
		direction_opposite='outbound'
		addr_match_direction='saddr'
		addr_match_direction_opposite='daddr'
		;;
	('outbound')
		direction_opposite='inbound'
		addr_match_direction='daddr'
		addr_match_direction_opposite='saddr'
		;;
	esac

	# this could be made alot more efficient if we didn't manually pin reverse paths
	# e.g. we could just make two sets for allowed ipv4 and ipv6
	# and then a third set for just interfaces.
	# and then use the rp_filter rule
	# however, the goal is to prevent leaks at all costs.
	# and this is byfar the most strict way to do it.
	#
	# e.g. a route could be published on a semi-trusted network that takes higher priority
	# like a lan network.  if that route is in the allow set for a different interface
	# then it's possible traffic could leak out.
	for ifname in "${!if_union[@]}"; do
		local ifname_hash=''
		hash_ifname ifname_hash "$ifname"

		local -A x_fwd_chain=()
		local -A x_ctrev=()
		for x_addrtype in ipv4 ipv6; do
			local addrtype_keyword=''
			case "$x_addrtype" in
			('ipv4') addrtype_keyword='ip' ;;
			('ipv6') addrtype_keyword='ip6' ;;
			esac

			for x_proto in tcp udp; do
				print "add set inet tornet fwd-cons-${ifname_hash}-${direction}-${x_addrtype}-${x_proto} { type ${x_addrtype}_addr . inet_service; flags interval; auto-merge; comment \"if=$ifname\"; }"
				print "add chain inet tornet fwd-${ifname_hash}-${direction}-${x_addrtype}-${x_proto} { comment \"if=${ifname}\"; }"
				print "add rule inet tornet fwd-${ifname_hash}-${direction}-${x_addrtype}-${x_proto} ${addrtype_keyword} ${addr_match_direction} . ${x_proto} dport @fwd-cons-${ifname_hash}-${direction}-${x_addrtype}-${x_proto} accept"
				x_fwd_chain["${x_addrtype} . ${x_proto}"]="goto fwd-${ifname_hash}-${direction}-${x_addrtype}-${x_proto}"
			done

			print "add set inet tornet fwd-ips-${ifname_hash}-${direction}-${x_addrtype} { type ${x_addrtype}_addr; flags interval; auto-merge; comment \"if=$ifname\"; }"
			print "add chain inet tornet fwd-${ifname_hash}-${direction}-${x_addrtype}-revct { comment \"if=${ifname}\"; }"
			print "add chain inet tornet fwd-${ifname_hash}-${direction_opposite}-${x_addrtype}-revct { comment \"if=${ifname}\"; }"
			print "add rule inet tornet fwd-${ifname_hash}-${direction}-${x_addrtype}-revct ${addrtype_keyword} ${addr_match_direction_opposite} @fwd-ips-${ifname_hash}-${direction}-${x_addrtype} accept"
			x_ctrev["${x_addrtype}"]="jump fwd-${ifname_hash}-${direction_opposite}-${x_addrtype}-revct"
		done
		print "add chain inet tornet fwd-${ifname_hash}-${direction} { comment \"if=${ifname}\"; }"
		printf '%s' "add rule inet tornet fwd-${ifname_hash}-${direction} ct state related,established meta nfproto "; make_vmap x_ctrev; printf '\n'
		printf '%s' "add rule inet tornet fwd-${ifname_hash}-${direction} meta nfproto . meta l4proto "; make_vmap x_fwd_chain; printf '\n'

	done

	for ifname in "${!x[@]}"; do
		local ifname_hash=''
		hash_ifname ifname_hash "$ifname"

		matchrules_uns="${x["$ifname"]}"

		set -f
		eval "local -a matchrules=( $matchrules_uns )"
		set +f

		# shellcheck disable=SC2154
		for matchrule in "${matchrules[@]}"; do
			IFS=, read -r addr portspec protospec <<< "$matchrule"
			IFS=+ read -r -a protos <<< "$protospec"

			case "$addr" in
			(*':'*) addrtype='ipv6' ;;
			(*'.'*) addrtype='ipv4' ;;
			esac

			if [ "$portspec" = '*' ]; then
				portspec='0-65535'
			fi

			for proto in "${protos[@]}"; do
				print "add element inet tornet fwd-cons-${ifname_hash}-${direction}-${addrtype}-${proto} { $addr . $portspec }"
			done

			print "add element inet tornet fwd-ips-${ifname_hash}-${direction}-${addrtype} { $addr }"
			print "add element inet tornet no-tproxy-${direction}-${addrtype} { $addr }"
		done

	done
}

do_pres 'inbound' TORNET_CONFIG_FIREWALL_ALLOW_INBOUND_IF
do_pres 'outbound' TORNET_CONFIG_FIREWALL_ALLOW_OUTBOUND_IF
)
table inet tornet {
	chain filter_forward-inbound {
		fib saddr . iif oif missing drop
$(
do_fwd_vm inbound
)
	}

	chain filter_forward-outbound {
$(
do_fwd_vm outbound
)
		counter reject with icmpx admin-prohibited
	}

	chain filter_forward {
		type filter hook forward priority filter; policy drop;
		iifname != "${TORNET_CONFIG_IFNAME_HOST}" oifname != "${TORNET_CONFIG_IFNAME_HOST}" accept
		iifname ${TORNET_CONFIG_IFNAME_HOST} oifname "${TORNET_CONFIG_IFNAME_HOST}" accept

		iifname "${TORNET_CONFIG_IFNAME_HOST}" goto filter_forward-outbound
		goto filter_forward-inbound
	}

	chain filter_input {
		type filter hook input priority filter; policy accept;
		iifname != "${TORNET_CONFIG_IFNAME_HOST}" accept

		meta mark ${TORNET_CONFIG_FWMARK} accept
		tcp dport 53 reject with icmpx admin-prohibited
		udp dport 53 reject with icmpx admin-prohibited

		ct state established,related counter accept
	}

	chain nat_prerouting {
		type nat hook prerouting priority mangle - 1; policy accept;
		iifname != "${TORNET_CONFIG_IFNAME_HOST}" accept
		
		counter udp dport 53 redirect to :9453
	}

	chain mangle_prerouting {
		type filter hook prerouting priority mangle; policy accept;
		iifname != "${TORNET_CONFIG_IFNAME_HOST}" accept

		ip daddr @no-tproxy-outbound-ipv4 accept
		ip6 daddr @no-tproxy-outbound-ipv6 accept

		ct state related,established ip daddr @no-tproxy-inbound-ipv4 accept
		ct state related,established ip6 daddr @no-tproxy-inbound-ipv6 accept

		meta l4proto tcp tproxy to :9429 meta mark set ${TORNET_CONFIG_FWMARK} counter accept
	}
}

table ip tornet
delete table ip tornet
table ip tornet {
	chain nat_postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		iifname "${TORNET_CONFIG_IFNAME_HOST}" oifname != "${TORNET_CONFIG_IFNAME_HOST}" masquerade
	}
}
EOF

for family in ipv4 ipv6; do
    nft -j list set inet tornet "no-tproxy-outbound-${family}" | jq -r '.nftables[1].set.elem[] |
  if type == "string" then .
  elif has("prefix") then "\(.prefix.addr)/\(.prefix.len)"
  else empty
  end'
done > "/run/tornet/noproxy_outbound.tmp"
mv -- "/run/tornet/noproxy_outbound.tmp" "/run/tornet/noproxy_outbound"
