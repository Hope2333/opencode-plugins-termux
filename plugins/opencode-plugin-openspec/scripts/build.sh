#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/common.sh"
[[ -d "$REPO_DIR" ]] || { echo "repo not found; run make fetch first" >&2; exit 1; }
[[ -f "$REPO_DIR/package.json" ]] || { echo "missing package.json in repo" >&2; exit 1; }
need bun
log "running direct bun build"
(cd "$REPO_DIR" && bun build ./src/index.ts --outfile ./dist/index.js --target node --external @opencode-ai/plugin --external @opencode-ai/sdk)
[[ -f "$REPO_DIR/dist/index.js" ]] || { echo "build completed without dist/index.js" >&2; exit 1; }
