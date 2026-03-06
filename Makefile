SHELL := /data/data/com.termux/files/usr/bin/bash
.DEFAULT_GOAL := help

PLUGIN ?= omo
MODE ?= source
PACKAGER_NAME ?= Hope2333(幽零小喵) <u0catmiao@proton.me>
ODIR ?=
MIX ?= 0

ROOT := $(CURDIR)
PLUGINS_DIR := $(ROOT)/plugins

PLUGIN_DIR := $(shell tools/resolve-plugin-dir.sh "$(PLUGIN)" "$(ROOT)")

PLUGIN_DIRS := $(shell tools/list-plugin-dirs.sh "$(ROOT)")

.PHONY: help list fetch build stage deb pacman all batch clean

help:
	@echo "opencode-plugins-termux router"
	@echo
	@echo "Targets:"
	@echo "  make list"
	@echo "  make all PLUGIN=omo MODE=source"
	@echo "  make deb PLUGIN=opencode-qwencode-auth"
	@echo "  make pacman PLUGIN=opencode-qwen-auth"
	@echo "  make batch"
	@echo
	@echo "Vars:"
	@echo "  PLUGIN: key in plugins.json (omo/qwen-oauth-*) or plugins/<dir>"
	@echo "  MODE: source (default)"
	@echo "  ODIR: output directory override"
	@echo "  MIX=1: flatten artifacts"

list:
	@tools/list-plugins.sh "$(ROOT)"

fetch:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" fetch

build:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" build

stage:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" stage MODE="$(MODE)"

deb:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" deb MODE="$(MODE)" PACKAGER_NAME="$(PACKAGER_NAME)" ODIR="$(ODIR)" MIX="$(MIX)"

pacman:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" pacman MODE="$(MODE)" PACKAGER_NAME="$(PACKAGER_NAME)" ODIR="$(ODIR)" MIX="$(MIX)"

all:
	@if [ -z "$(PLUGIN_DIR)" ]; then echo "unknown plugin: $(PLUGIN)" >&2; exit 1; fi
	@$(MAKE) -C "$(PLUGIN_DIR)" all MODE="$(MODE)" PACKAGER_NAME="$(PACKAGER_NAME)" ODIR="$(ODIR)" MIX="$(MIX)"

batch:
	@for dir in $(PLUGIN_DIRS); do \
		$(MAKE) -C "$$dir" all MODE="$(MODE)" PACKAGER_NAME="$(PACKAGER_NAME)" ODIR="$(ODIR)" MIX="$(MIX)"; \
	done

clean:
	@for dir in $(PLUGIN_DIRS); do \
		$(MAKE) -C "$$dir" clean; \
	done
