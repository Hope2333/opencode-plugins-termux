#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/plugin.env"

WORK="${PLUGIN_WORK:-$ROOT/.work}"
REPO_DIR="${PLUGIN_REPO_DIR:-$ROOT/repo}"
STAGING_DIR="${PLUGIN_STAGING_DIR:-$WORK/staging}"
STAGED_DIR="$STAGING_DIR/$PLUGIN_NAME"
DEBUG_DIR="${PLUGIN_DEBUG_DIR:-$ROOT/debug}"
DEBUG_STAGED="$DEBUG_DIR/staged"
PACKING_DIR="${PLUGIN_PACKING_DIR:-$ROOT/packing}"
DEB_OUT_DIR="${PLUGIN_DEB_DIR:-$PACKING_DIR/deb}"
PAC_OUT_DIR="${PLUGIN_PAC_DIR:-$PACKING_DIR/pacman}"
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
PACKAGER_NAME="${PACKAGER_NAME:-Hope2333(幽零小喵) <u0catmiao@proton.me>}"
PKGREL="${PKGREL:-1}"
PLUGIN_PACKAGE_NAME="${PLUGIN_PACKAGE_NAME:-opencode-plugin-$PLUGIN_KEY}"

log() {
  printf '[plugin:%s] %s\n' "$PLUGIN_KEY" "$*"
}

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "missing command: $1" >&2
    exit 1
  }
}

ensure_dir() {
  mkdir -p "$1"
}

plugin_version() {
  local p="${1:-$STAGED_DIR/package.json}"
  python3 - "$p" <<'PY'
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
}

ensure_root_entry() {
  local entry="$PLUGIN_ENTRY"
  if [[ -f "$STAGED_DIR/dist/$entry" && ! -f "$STAGED_DIR/$entry" ]]; then
    cp -f "$STAGED_DIR/dist/$entry" "$STAGED_DIR/$entry"
  fi
}

_pkg_version() {
  local p="$REPO_DIR/package.json"
  python3 - "$p" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1])
v=""
if p.exists():
    try:
        v=json.loads(p.read_text()).get("version","")
    except Exception:
        pass
print(v)
PY
}

_is_semver() {
  [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]
}

ensure_repo_ref() {
  [[ -d "$REPO_DIR/.git" ]] || return 0
  local ref="${PLUGIN_REF:-}"
  if [[ -n "$ref" ]]; then
    git -C "$REPO_DIR" fetch --tags
    git -C "$REPO_DIR" checkout "$ref"
    return 0
  fi

  local version
  version="$(_pkg_version)"
  if ! _is_semver "$version"; then
    log "package.json version invalid; trying GitHub release tag"
    git -C "$REPO_DIR" fetch --tags
    local tag
    tag="$(git -C "$REPO_DIR" tag --list | sort -V | tail -n1)"
    if [[ -n "$tag" ]]; then
      git -C "$REPO_DIR" checkout "$tag"
    fi
  fi
}
