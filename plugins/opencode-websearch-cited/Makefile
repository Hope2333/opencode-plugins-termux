SHELL := /data/data/com.termux/files/usr/bin/bash
.DEFAULT_GOAL := help

MODE ?= source
PACKAGER_NAME ?= Hope2333(幽零小喵) <u0catmiao@proton.me>
ODIR ?=
MIX ?= 0

ROOT := $(CURDIR)
SCRIPTS := $(ROOT)/scripts
OUT_ROOT := $(if $(ODIR),$(ODIR),$(ROOT)/packing)

.PHONY: help fetch build stage deb pacman all clean

help:
	@echo "opencode-websearch-cited plugin package"
	@echo
	@echo "Targets:"
	@echo "  make fetch"
	@echo "  make build"
	@echo "  make stage MODE=source"
	@echo "  make deb"
	@echo "  make pacman"
	@echo "  make all"
	@echo
	@echo "Vars:"
	@echo "  MODE: source (default)"
	@echo "  ODIR: output directory override"
	@echo "  MIX=1: flatten artifacts"

fetch:
	@bash $(SCRIPTS)/fetch.sh

build:
	@bash $(SCRIPTS)/build.sh

stage:
	@bash $(SCRIPTS)/stage.sh $(MODE)

deb:
	@PACKAGER_NAME="$(PACKAGER_NAME)" bash $(SCRIPTS)/package_deb.sh
	@if [ "$(MIX)" = "1" ]; then \
		mkdir -p "$(OUT_ROOT)" && cp -f "$(ROOT)/packing/deb"/*.deb "$(OUT_ROOT)/" 2>/dev/null || true; \
	else \
		mkdir -p "$(OUT_ROOT)/deb" && cp -f "$(ROOT)/packing/deb"/*.deb "$(OUT_ROOT)/deb/" 2>/dev/null || true; \
	fi

pacman:
	@PACKAGER_NAME="$(PACKAGER_NAME)" bash $(SCRIPTS)/package_pacman.sh
	@if [ "$(MIX)" = "1" ]; then \
		mkdir -p "$(OUT_ROOT)" && cp -f "$(ROOT)/packing/pacman"/*.pkg.tar.* "$(OUT_ROOT)/" 2>/dev/null || true; \
	else \
		mkdir -p "$(OUT_ROOT)/pacman" && cp -f "$(ROOT)/packing/pacman"/*.pkg.tar.* "$(OUT_ROOT)/pacman/" 2>/dev/null || true; \
	fi

all: fetch build stage deb pacman

clean:
	@rm -rf .work packing debug/staged packaging/deb/work packaging/pacman/pkg packaging/pacman/src repo
	@echo "Clean complete"
