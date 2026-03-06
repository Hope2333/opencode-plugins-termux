#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

need makepkg

[[ -d "$STAGED_DIR" ]] || {
  echo "staging missing; run make stage" >&2
  exit 1
}

VERSION="$(plugin_version)"

PKG_ROOT="$ROOT/packaging/pacman"
TMP_MAKEPKG_CONF="$PKG_ROOT/.makepkg-plugin.conf"
TMP_PKGBUILD="$PKG_ROOT/.PKGBUILD.$PLUGIN_KEY.tmp"

rm -rf "$PKG_ROOT/pkg" "$PKG_ROOT/src"
cp /data/data/com.termux/files/usr/etc/makepkg.conf "$TMP_MAKEPKG_CONF"
printf "\nPACKAGER=%q\n" "$PACKAGER_NAME" >>"$TMP_MAKEPKG_CONF"

cp "$PKG_ROOT/PKGBUILD" "$TMP_PKGBUILD"
sed -i "s/^pkgver=.*/pkgver=$VERSION/" "$TMP_PKGBUILD"
sed -i "s/^pkgrel=.*/pkgrel=$PKGREL/" "$TMP_PKGBUILD"

(cd "$PKG_ROOT" && STAGED_PREFIX="$STAGED_DIR" PLUGIN_NAME="$PLUGIN_NAME" PLUGIN_KEY="$PLUGIN_KEY" \
  makepkg --config "$TMP_MAKEPKG_CONF" -f --noconfirm -p "$(basename "$TMP_PKGBUILD")")

ensure_dir "$PAC_OUT_DIR"
cp -f "$PKG_ROOT"/*.pkg.tar.* "$PAC_OUT_DIR/" 2>/dev/null || true

ensure_dir "$DEBUG_DIR"
cp -f "$PAC_OUT_DIR"/*.pkg.tar.* "$DEBUG_DIR/" 2>/dev/null || true

rm -f "$TMP_MAKEPKG_CONF" "$TMP_PKGBUILD"
