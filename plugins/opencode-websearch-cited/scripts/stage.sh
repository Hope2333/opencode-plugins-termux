#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/scripts/common.sh"

MODE="${1:-source}"

[[ -d "$REPO_DIR" ]] || {
  echo "repo not found; run make fetch first" >&2
  exit 1
}

rm -rf "$STAGED_DIR"
ensure_dir "$STAGED_DIR"

(
  cd "$REPO_DIR"
  tar --exclude='.git' --exclude='.github' --exclude='docs' --exclude='doc' \
      --exclude='test' --exclude='tests' --exclude='benchmarks' --exclude='node_modules' \
      -cf - .
) | (
  cd "$STAGED_DIR"
  tar -xf -
)

ensure_root_entry

need python3
need ffmpeg

python3 - "$STAGED_DIR" <<'PY'
import sys,subprocess
from pathlib import Path

root = Path(sys.argv[1])
exts = {".png", ".jpg", ".jpeg", ".webp"}
images = [p for p in root.rglob("*") if p.is_file() and p.suffix.lower() in exts]
if not images:
    raise SystemExit(0)

mapping = {}
for p in images:
    out = p.with_suffix(".avif")
    cmd = [
        "ffmpeg", "-nostdin", "-i", str(p),
        "-c:v", "libaom-av1", "-still-picture", "1",
        "-crf", "48", "-b:v", "0", "-preset", "slower",
        "-pix_fmt", "yuv444p12le", "-row-mt", "1",
        "-tile-rows", "1", "-tile-columns", "2",
        "-y", str(out),
    ]
    subprocess.run(cmd, check=True)
    mapping[p.relative_to(root).as_posix()] = out.relative_to(root).as_posix()
    p.unlink()

for md in root.rglob("*"):
    if md.suffix.lower() not in {".md", ".markdown", ".mdx"}:
        continue
    text = md.read_text(encoding="utf-8", errors="ignore")
    updated = text
    for old, new in mapping.items():
        updated = updated.replace(old, new).replace(f"./{old}", f"./{new}")
    if updated != text:
        md.write_text(updated, encoding="utf-8")
PY

ensure_dir "$DEBUG_STAGED"
rm -rf "$DEBUG_STAGED" 2>/dev/null || true
ensure_dir "$DEBUG_STAGED"
cp -a "$STAGED_DIR/." "$DEBUG_STAGED/" 2>/dev/null || true

if [[ "$MODE" == "source" ]]; then
  if [[ -f "$STAGED_DIR/$PLUGIN_ENTRY" ]]; then
    :
  elif [[ -f "$STAGED_DIR/dist/$PLUGIN_ENTRY" ]]; then
    :
  else
    echo "warning: entry not found ($PLUGIN_ENTRY or dist/$PLUGIN_ENTRY)" >&2
  fi
fi
