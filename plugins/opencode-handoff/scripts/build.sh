#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/common.sh"
[[ -d "$REPO_DIR" ]] || { echo "repo not found; run make fetch first" >&2; exit 1; }
[[ -f "$REPO_DIR/package.json" ]] || { echo "missing package.json in repo" >&2; exit 1; }
need npm
need bun
rm -rf "$REPO_DIR/node_modules" "$REPO_DIR/package-lock.json" 2>/dev/null || true
log "installing dependencies with npm"
(cd "$REPO_DIR" && npm install --ignore-scripts --no-audit --no-fund)
ensure_dir "$REPO_DIR/dist"
log "running bun bundle for source plugin"
(cd "$REPO_DIR" && bun build ./src/plugin.ts --outfile ./dist/index.js --target node --format esm --external @opencode-ai/plugin --external @opencode-ai/sdk)
[[ -f "$REPO_DIR/dist/index.js" ]] || { echo "build completed without dist/index.js" >&2; exit 1; }
