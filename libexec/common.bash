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


print() {
	printf '%s\n' "$@" ||:
}

error() {
	if [ $# -eq 0 ]; then
		return 0
	fi
	print "$(basename -- "$0"): ${1}" >&2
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

# strip FQDN to prevent leaks
declare -g TORNET_HOST_HOSTNAME="${HOSTNAME%%.*}"
declare -g TORNET_NS_HOSTNAME="${TORNET_HOST_HOSTNAME}-tornet"
