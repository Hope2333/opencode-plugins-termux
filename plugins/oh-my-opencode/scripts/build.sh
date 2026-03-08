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

if [[ "$PLUGIN_NAME" == "oh-my-opencode" ]]; then
  need npm
  need node
  need python3

  log "oh-my-opencode: pruning android-incompatible deps"
  python3 - "$REPO_DIR/package.json" <<'PY'
import json,sys
from pathlib import Path

p = Path(sys.argv[1])
d = json.loads(p.read_text())
changed = False
prune = {"@code-yeongyu/comment-checker"}

for key in ("dependencies", "devDependencies", "optionalDependencies"):
    obj = d.get(key)
    if isinstance(obj, dict):
        for dep in list(obj.keys()):
            if dep in prune:
                del obj[dep]
                changed = True

if changed:
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n")
PY

  rm -rf "$REPO_DIR/node_modules" "$REPO_DIR/package-lock.json" "$REPO_DIR/bun.lock" "$REPO_DIR/bun.lockb" 2>/dev/null || true
  log "oh-my-opencode: npm install (ignore scripts)"
  (cd "$REPO_DIR" && npm install --ignore-scripts --no-audit --no-fund)

  log "oh-my-opencode: add ast-grep napi for termux"
  (cd "$REPO_DIR" && npm install --no-audit --no-fund --save-prod @ast-grep/napi)

  log "oh-my-opencode: apply adaptive termux patches"
  python3 "$ROOT/scripts/apply_termux_patches.py" "$REPO_DIR"

  mkdir -p "$REPO_DIR/src"
  cat >"$REPO_DIR/src/shims-termux.d.ts" <<'DTS'
declare module "@ast-grep/napi";
DTS

  [[ -f "$REPO_DIR/node_modules/typescript/bin/tsc" ]] || {
    echo "typescript not installed correctly" >&2
    exit 1
  }

  log "oh-my-opencode: tsc emit to dist/"
  node "$REPO_DIR/node_modules/typescript/bin/tsc" -p "$REPO_DIR/tsconfig.json" --pretty false

  log "oh-my-opencode: prune to production dependencies for packaged runtime"
  (cd "$REPO_DIR" && npm prune --omit=dev)

  if [[ -f "$REPO_DIR/assets/oh-my-opencode.schema.json" && ! -f "$REPO_DIR/dist/oh-my-opencode.schema.json" ]]; then
    mkdir -p "$REPO_DIR/dist"
    cp -f "$REPO_DIR/assets/oh-my-opencode.schema.json" "$REPO_DIR/dist/oh-my-opencode.schema.json"
  fi

  exit 0
fi

_npm_install_fallback() {
  if ! (cd "$REPO_DIR" && npm install); then
    log "npm install failed; retrying with linux platform compatibility flags"
    (cd "$REPO_DIR" && npm_config_platform=linux npm_config_force=true npm install --force)
  fi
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

if command -v bun >/dev/null 2>&1 && [[ "${PLUGIN_FORCE_NPM:-0}" != "1" ]]; then
  (cd "$REPO_DIR" && (bun run build || bun run compile || npm run build || npm run compile || true))
else
  (cd "$REPO_DIR" && (npm run build || npm run compile || true))
fi
