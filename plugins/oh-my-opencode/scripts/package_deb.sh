#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

need dpkg-deb

[[ -d "$STAGED_DIR" ]] || {
  echo "staging missing; run make stage" >&2
  exit 1
}

VERSION="$(plugin_version)"
OUT_ROOT="$WORK/pkg-deb-$PLUGIN_KEY"
OUT_PKG="$OUT_ROOT$PREFIX/lib/opencode/plugins/$PLUGIN_NAME"
OUT_BIN="$OUT_ROOT$PREFIX/bin"

rm -rf "$OUT_ROOT"
ensure_dir "$OUT_PKG"
ensure_dir "$OUT_BIN"
ensure_dir "$OUT_ROOT/DEBIAN"
chmod 755 "$OUT_ROOT" "$OUT_ROOT/DEBIAN"

cp -a "$STAGED_DIR/." "$OUT_PKG/"

cat >"$OUT_BIN/oh-my-opencode" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
exec /data/data/com.termux/files/usr/bin/bun \
  /data/data/com.termux/files/usr/lib/opencode/plugins/oh-my-opencode/dist/cli/index.js "$@"
EOF
chmod 755 "$OUT_BIN/oh-my-opencode"

cat >"$OUT_ROOT/DEBIAN/control" <<EOF
Package: ${PLUGIN_PACKAGE_NAME}
Version: ${VERSION}
Architecture: all
Maintainer: ${PACKAGER_NAME}
Depends: opencode
Provides: opencode-plugin-${PLUGIN_KEY}
Conflicts: opencode-plugin-${PLUGIN_KEY}
Replaces: opencode-plugin-${PLUGIN_KEY}
Description: OpenCode plugin package (${PLUGIN_NAME})
EOF

cat >"$OUT_ROOT/DEBIAN/prerm" <<'PRERM'
#!/data/data/com.termux/files/usr/bin/bash
set -e
HOOK_RUNNER="/data/data/com.termux/files/usr/lib/opencode/tools/run-system-skills.sh"
if [[ -x "$HOOK_RUNNER" ]]; then
  OPENCODE_HOOK_STRICT=0 OPENCODE_HOOK_ENABLE_NETWORK=0 "$HOOK_RUNNER" pre_remove || true
fi
exit 0
PRERM
chmod 755 "$OUT_ROOT/DEBIAN/prerm"

cat >"$OUT_ROOT/DEBIAN/postrm" <<'POSTRM'
#!/data/data/com.termux/files/usr/bin/bash
set -e
HOOK_RUNNER="/data/data/com.termux/files/usr/lib/opencode/tools/run-system-skills.sh"
if [[ -x "$HOOK_RUNNER" ]]; then
  OPENCODE_HOOK_STRICT=0 OPENCODE_HOOK_ENABLE_NETWORK=0 "$HOOK_RUNNER" post_remove || true
fi
exit 0
POSTRM
chmod 755 "$OUT_ROOT/DEBIAN/postrm"

ensure_dir "$DEB_OUT_DIR"
dpkg-deb --build "$OUT_ROOT" "$DEB_OUT_DIR/${PLUGIN_PACKAGE_NAME}_${VERSION}_all.deb" >/dev/null

ensure_dir "$DEBUG_DIR"
cp -f "$DEB_OUT_DIR/${PLUGIN_PACKAGE_NAME}_${VERSION}_all.deb" "$DEBUG_DIR/" 2>/dev/null || true

echo "$DEB_OUT_DIR/${PLUGIN_PACKAGE_NAME}_${VERSION}_all.deb"
