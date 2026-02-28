SHELL := /bin/bash
.DEFAULT_GOAL := help

PLUGIN ?= omo
MODE ?= source
PACKAGER_NAME ?= Hope2333(幽零小喵) <u0catmiao@proton.me>
ODIR ?=
MIX ?= 0

ROOT := $(CURDIR)
TOOLS := $(ROOT)/tools
OUT_ROOT := $(if $(ODIR),$(ODIR),$(ROOT)/packing)
DEB_SRC_DIR := $(if $(OPL_DEB_DIR),$(OPL_DEB_DIR),$(ROOT)/packaging/deb)
PAC_SRC_DIR := $(if $(OPL_PAC_DIR),$(OPL_PAC_DIR),$(ROOT)/packaging/pacman)

.PHONY: help fetch stage deb pacman all matrix clean list

help:
	@echo "opencode-plugins-termux builder"
	@echo
	@echo "Targets:"
	@echo "  make list"
	@echo "  make fetch PLUGIN=omo"
	@echo "  make all PLUGIN=omo MODE=source"
	@echo "  make all PLUGIN=qwen-oauth-gd MODE=source"
	@echo "  make all PLUGIN=qwen-oauth-fox MODE=source"
	@echo
	@echo "Vars:"
	@echo "  PLUGIN: omo | qwen-oauth-gd | qwen-oauth-fox"
	@echo "  MODE: source (default)"
	@echo "  ODIR: output directory override"
	@echo "  MIX=1: flatten artifacts"

list:
	@bash $(TOOLS)/plugin-builder.sh list

fetch:
	@bash $(TOOLS)/plugin-builder.sh fetch $(PLUGIN)

stage:
	@bash $(TOOLS)/plugin-builder.sh stage $(PLUGIN) $(MODE)

deb:
	@bash $(TOOLS)/plugin-builder.sh package-deb $(PLUGIN) "$(PACKAGER_NAME)"
	@if [ "$(MIX)" = "1" ]; then \
		mkdir -p "$(OUT_ROOT)" && cp -f "$(DEB_SRC_DIR)"/*.deb "$(OUT_ROOT)/" 2>/dev/null || true; \
	else \
		mkdir -p "$(OUT_ROOT)/deb" && cp -f "$(DEB_SRC_DIR)"/*.deb "$(OUT_ROOT)/deb/" 2>/dev/null || true; \
	fi

pacman:
	@bash $(TOOLS)/plugin-builder.sh package-pacman $(PLUGIN) "$(PACKAGER_NAME)"
	@if [ "$(MIX)" = "1" ]; then \
		mkdir -p "$(OUT_ROOT)" && cp -f "$(PAC_SRC_DIR)"/*.pkg.tar.* "$(OUT_ROOT)/" 2>/dev/null || true; \
	else \
		mkdir -p "$(OUT_ROOT)/pacman" && cp -f "$(PAC_SRC_DIR)"/*.pkg.tar.* "$(OUT_ROOT)/pacman/" 2>/dev/null || true; \
	fi

all: fetch stage deb pacman

matrix:
	@echo "No matrix target yet (plugins are shipped separately)."

clean:
	rm -rf .work staging packaging/deb packaging/pacman
	@echo "Clean complete"
