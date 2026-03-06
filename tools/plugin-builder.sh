#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGINS_JSON="$ROOT/plugins/plugins.json"
WORK="${OPL_WORK:-$ROOT/.work}"
STAGING="${OPL_STAGING:-$ROOT/staging}"
DEB_DIR="${OPL_DEB_DIR:-$ROOT/packaging/deb}"
PAC_DIR="${OPL_PAC_DIR:-$ROOT/packaging/pacman}"
KEEP_STAGING="${KEEP_STAGING:-0}"

need() { command -v "$1" >/dev/null 2>&1 || {
	echo "missing command: $1" >&2
	exit 1
}; }

plugin_field() {
	local key="$1" field="$2"
	python3 - "$PLUGINS_JSON" "$key" "$field" <<'PY'
import json,sys
p,key,field=sys.argv[1:]
d=json.load(open(p))
v=d.get("plugins",{}).get(key,{})
print(v.get(field,""))
PY
}

list_plugins() {
	python3 - "$PLUGINS_JSON" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
for k,v in d.get("plugins",{}).items():
    print(f"{k}\t{v.get('name','')}\t{v.get('repo','')}")
PY
}

fetch_plugin() {
	local key="$1"
	local repo dir pdir
	repo="$(plugin_field "$key" repo)"
	pdir="$(plugin_field "$key" dir)"
	[[ -n "$repo" ]] || {
		echo "unknown plugin key: $key" >&2
		exit 1
	}
	if [[ -n "$pdir" ]]; then
		dir="$ROOT/$pdir/repo"
	else
		dir="$WORK/$key/repo"
	fi
	mkdir -p "$WORK/$key"
	rm -rf "$dir"
	mkdir -p "$(dirname "$dir")"
	git clone "$repo" "$dir"
	echo "$dir"
}

stage_plugin() {
	local key="$1" mode="${2:-source}"
	local name dir entry pdir
	name="$(plugin_field "$key" name)"
	entry="$(plugin_field "$key" entry)"
	pdir="$(plugin_field "$key" dir)"
	[[ -n "$name" ]] || {
		echo "unknown plugin key: $key" >&2
		exit 1
	}
	if [[ -n "$pdir" ]]; then
		dir="$ROOT/$pdir/repo"
	else
		dir="$WORK/$key/repo"
	fi
	[[ -d "$dir" ]] || fetch_plugin "$key" >/dev/null
	rm -rf "$STAGING/$name"
	mkdir -p "$STAGING/$name"
	(
		cd "$dir"
		tar --exclude='.git' --exclude='.github' --exclude='docs' --exclude='doc' --exclude='test' --exclude='tests' --exclude='benchmarks' --exclude='node_modules' -cf - .
	) | (
		cd "$STAGING/$name"
		tar -xf -
	)

	# Avoid file-plugin name resolving to "dist"; mirror dist entry at repo root.
	if [[ -f "$STAGING/$name/dist/$entry" && ! -f "$STAGING/$name/$entry" ]]; then
		cp -f "$STAGING/$name/dist/$entry" "$STAGING/$name/$entry"
	fi

	if [[ -n "$pdir" ]]; then
		mkdir -p "$ROOT/$pdir/debug"
		cp -a "$STAGING/$name/." "$ROOT/$pdir/debug/staged" 2>/dev/null || true
	fi

	if [[ "$mode" == "source" ]]; then
		if [[ -f "$STAGING/$name/$entry" ]]; then
			:
		elif [[ -f "$STAGING/$name/dist/$entry" ]]; then
			:
		else
			echo "warning: entry not found ($entry or dist/$entry), keep source mode" >&2
		fi
	fi
}

package_deb() {
	local key="$1" maintainer="$2"
	local name version pkg out_root out_pkg
	name="$(plugin_field "$key" name)"
	[[ -d "$STAGING/$name" ]] || {
		echo "staging missing for $name" >&2
		exit 1
	}

	version="$(
		python3 - "$STAGING/$name/package.json" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
v="0.0.0"
if p.exists():
    try:
        v=json.loads(p.read_text()).get("version",v)
    except Exception:
        pass
print(v)
PY
	)"

	out_root="$WORK/pkg-deb-${key}"
	out_pkg="$out_root/data/data/com.termux/files/usr/lib/opencode/plugins/$name"
	rm -rf "$out_root"
	mkdir -p "$out_pkg" "$out_root/DEBIAN"
	chmod 755 "$out_root" "$out_root/DEBIAN"
	cp -a "$STAGING/$name/." "$out_pkg/"

	cat >"$out_root/DEBIAN/control" <<EOF
Package: opencode-plugin-${key}
Version: ${version}
Architecture: all
Maintainer: ${maintainer}
Depends: opencode
Description: OpenCode plugin package (${name})
EOF

	mkdir -p "$DEB_DIR"
	dpkg-deb --build "$out_root" "$DEB_DIR/opencode-plugin-${key}_${version}_all.deb" >/dev/null
	local pdir
	pdir="$(plugin_field "$key" dir)"
	if [[ -n "$pdir" ]]; then
		mkdir -p "$ROOT/$pdir/debug"
		cp -f "$DEB_DIR/opencode-plugin-${key}_${version}_all.deb" "$ROOT/$pdir/debug/" 2>/dev/null || true
	fi
	echo "$DEB_DIR/opencode-plugin-${key}_${version}_all.deb"
	if [[ "$KEEP_STAGING" != "1" ]]; then
		rm -rf "$out_root"
	fi
}

package_pacman() {
	local key="$1" packager="$2"
	local name version root pkgdir out
	name="$(plugin_field "$key" name)"
	[[ -d "$STAGING/$name" ]] || {
		echo "staging missing for $name" >&2
		exit 1
	}

	version="$(
		python3 - "$STAGING/$name/package.json" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
v="0.0.0"
if p.exists():
    try:
        v=json.loads(p.read_text()).get("version",v)
    except Exception:
        pass
print(v)
PY
	)"

	root="$WORK/pkg-pacman-${key}"
	pkgdir="$root/pkg"
	rm -rf "$root"
	mkdir -p "$pkgdir/data/data/com.termux/files/usr/lib/opencode/plugins/$name"
	cp -a "$STAGING/$name/." "$pkgdir/data/data/com.termux/files/usr/lib/opencode/plugins/$name/"

	mkdir -p "$PAC_DIR"
	out="$PAC_DIR/opencode-plugin-${key}-${version}-1-any.pkg.tar.xz"
	(cd "$pkgdir" && tar -cJf "$out" .)
	local pdir
	pdir="$(plugin_field "$key" dir)"
	if [[ -n "$pdir" ]]; then
		mkdir -p "$ROOT/$pdir/debug"
		cp -f "$out" "$ROOT/$pdir/debug/" 2>/dev/null || true
	fi
	echo "$out"
	if [[ "$KEEP_STAGING" != "1" ]]; then
		rm -rf "$root"
	fi
}

main() {
	local cmd="${1:-help}"
	case "$cmd" in
	list)
		list_plugins
		;;
	fetch)
		shift
		fetch_plugin "${1:-}" >/dev/null
		;;
	stage)
		shift
		stage_plugin "${1:-}" "${2:-source}"
		;;
	package-deb)
		shift
		package_deb "${1:-}" "${2:-Hope2333}"
		;;
	package-pacman)
		shift
		package_pacman "${1:-}" "${2:-Hope2333}"
		;;
	*)
		echo "usage: plugin-builder.sh list|fetch <key>|stage <key> [mode]|package-deb <key> [maintainer]|package-pacman <key> [packager]" >&2
		exit 1
		;;
	esac
}

need git
need python3
main "$@"
