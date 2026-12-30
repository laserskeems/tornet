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


PREFIX  ?= /usr/local
BINDIR  ?= $(PREFIX)/bin
SYSCONFDIR ?= /etc
LIBEXECDIR ?= $(PREFIX)/libexec
DESTDIR ?=

CONFIG_DESTDIR := $(DESTDIR)$(SYSCONFDIR)/tornet
LIBEXEC_DESTDIR := $(DESTDIR)$(LIBEXECDIR)/tornet

BINFILES := $(wildcard bin/*)
LIBEXECFILES := $(wildcard libexec/*)
CONFIG_DIR := config

OVERWRITE_CONFIG ?= 0

.PHONY: all install help

all:

install:
	install -d "$(DESTDIR)$(BINDIR)" "$(CONFIG_DESTDIR)"
	for file in $(BINFILES); do \
		install -m 0755 "$$file" "$(DESTDIR)$(BINDIR)/$$(basename "$$file")"; \
	done
	install -d "$(LIBEXEC_DESTDIR)"
	for file in $(LIBEXECFILES); do \
		install -m 0755 "$$file" "$(LIBEXEC_DESTDIR)/$$(basename "$$file")"; \
	done
	@test -d "$(CONFIG_DIR)" || { echo "Missing config directory: $(CONFIG_DIR)" >&2; exit 1; }
	@if [ "$(OVERWRITE_CONFIG)" = 1 ]; then \
		cp -v -R "$(CONFIG_DIR)/." "$(CONFIG_DESTDIR)/"; \
	else \
		cp -v -Rn "$(CONFIG_DIR)/." "$(CONFIG_DESTDIR)/"; \
	fi

help:
	@printf '%s\n' \
	  'Targets:' \
	  '  all       No build step (programs are prebuilt)' \
	  '  install   Install binaries and configuration' \
	  '  help      Show this help' \
                                      \
	  'Variables:' \
	  '  PREFIX             Install prefix (default: /usr/local)' \
	  '  BINDIR             Binary directory (default: $(PREFIX)/bin)' \
	  '  LIBEXECDIR         Libexec directory (default: $(PREFIX)/libexec)' \
	  '  SYSCONFDIR         System config directory (default: /etc)' \
	  '  DESTDIR            Staging root for package installs' \
	  '  OVERWRITE_CONFIG   Replace existing config files (default: 0; set to 1)'