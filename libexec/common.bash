print() {
	printf '%s\n' "$@" ||:
}

error() {
	if [ $# -eq 0 ]; then
		return 0
	fi
	print "${0}: ${1}" >&2
	shift
	if [ $# -gt 1 ]; then
		print "$@"
	fi
}

die() {
	error "$@"
	exit 1
}

declare -g -A TORNET_CONFIG_FIREWALL_ALLOW_INBOUND_IF=()
declare -g -A TORNET_CONFIG_FIREWALL_ALLOW_OUTBOUND_IF=()

# shellcheck source=SCRIPTDIR/../config/tornet.conf
if [ -r /etc/tornet/tornet.conf ]; then
	. /etc/tornet/tornet.conf
else
	die "cannot read config"
fi

if [ "$TORNET_CONFIG_IFNAME_HOST" = "$TORNET_CONFIG_IFNAME_NS" ]; then
	die "TORNET_CONFIG_IFNAME_HOST and TORNET_CONFIG_IFNAME_NS must not be the same."
fi
