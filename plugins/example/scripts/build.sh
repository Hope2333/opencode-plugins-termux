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

if command -v bun >/dev/null 2>&1 && [[ "${PLUGIN_FORCE_NPM:-0}" != "1" ]]; then
  (cd "$REPO_DIR" && (bun install || npm install --ignore-scripts --no-audit --no-fund))
else
  need npm
  (cd "$REPO_DIR" && npm install --ignore-scripts --no-audit --no-fund)
fi

if command -v bun >/dev/null 2>&1 && [[ "${PLUGIN_FORCE_NPM:-0}" != "1" ]]; then
  (cd "$REPO_DIR" && (bun run build || bun run compile || npm run build || npm run compile || true))
else
  (cd "$REPO_DIR" && (npm run build || npm run compile || true))
fi
