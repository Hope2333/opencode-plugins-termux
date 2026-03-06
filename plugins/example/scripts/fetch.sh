#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

if [[ -d "$REPO_DIR" ]]; then
  log "using local template repo"
  exit 0
fi

if [[ -n "$PLUGIN_REPO" ]]; then
  need git
  rm -rf "$REPO_DIR"
  ensure_dir "$(dirname "$REPO_DIR")"
  log "cloning $PLUGIN_REPO"
  git clone "$PLUGIN_REPO" "$REPO_DIR"
  exit 0
fi

echo "template repo missing; create $REPO_DIR or set PLUGIN_REPO" >&2
exit 1
