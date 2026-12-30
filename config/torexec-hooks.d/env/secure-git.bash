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


GIT_CONFIG_COUNT=$((${GIT_CONFIG_COUNT:--1} + 1))
eval export GIT_CONFIG_KEY_${GIT_CONFIG_COUNT}='protocol.http.allow' GIT_CONFIG_VALUE_${GIT_CONFIG_COUNT}='never'
GIT_CONFIG_COUNT=$((${GIT_CONFIG_COUNT:--1} + 1))
eval export GIT_CONFIG_KEY_${GIT_CONFIG_COUNT}='protocol.git.allow' GIT_CONFIG_VALUE_${GIT_CONFIG_COUNT}='never'
export GIT_CONFIG_COUNT
