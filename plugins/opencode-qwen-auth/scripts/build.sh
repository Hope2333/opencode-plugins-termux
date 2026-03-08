#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

[[ -d "$REPO_DIR" ]] || {
  echo "repo not found; run make fetch first" >&2
  exit 1
}

[[ -f "$REPO_DIR/package.json" ]] || {
  echo "missing package.json in repo" >&2
  exit 1
}

_npm_install_fallback() {
  if ! (cd "$REPO_DIR" && npm install); then
    log "npm install failed; retrying with linux platform compatibility flags"
    (cd "$REPO_DIR" && npm_config_platform=linux npm_config_force=true npm install --force)
  fi
}

_ensure_tsc() {
  if [[ ! -x "$REPO_DIR/node_modules/.bin/tsc" ]]; then
    need npm
    log "typescript missing; installing temp build deps"
    (cd "$REPO_DIR" && npm install --no-save --no-audit --no-fund --no-package-lock typescript @types/node)
  fi
}

_run_tsc() {
  need node
  node "$REPO_DIR/node_modules/typescript/bin/tsc" -p tsconfig.build.json
}

if command -v bun >/dev/null 2>&1 && [[ "${PLUGIN_FORCE_NPM:-0}" != "1" ]]; then
  if ! (cd "$REPO_DIR" && bun install); then
    log "bun install failed; falling back to npm"
    need npm
    _npm_install_fallback
  fi
else
  need npm
  _npm_install_fallback
fi

# Upstream build is tsc; avoid npm/bun scripts to prevent /usr/bin/env shebang issues on Termux.
log "running tsc build"
_ensure_tsc
(cd "$REPO_DIR" && _run_tsc)

log "pruning to production dependencies for packaged runtime"
(cd "$REPO_DIR" && npm prune --omit=dev)
