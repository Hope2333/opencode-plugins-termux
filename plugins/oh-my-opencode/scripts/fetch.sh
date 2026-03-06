#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

need git

[[ -n "$PLUGIN_REPO" ]] || {
  echo "plugin repo not set in plugin.env" >&2
  exit 1
}

rm -rf "$REPO_DIR"
ensure_dir "$(dirname "$REPO_DIR")"
log "cloning $PLUGIN_REPO"
git clone "$PLUGIN_REPO" "$REPO_DIR"
ensure_repo_ref
