#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

key="${1:-}"
root="${2:-$(pwd)}"

python3 - "$root" "$key" <<'PY'
import json,sys,os

root = sys.argv[1]
key = sys.argv[2]
plugins_dir = os.path.join(root, "plugins")
json_path = os.path.join(plugins_dir, "plugins.json")
dir_path = ""

try:
    data = json.load(open(json_path))
    info = data.get("plugins", {}).get(key, {})
    cand = info.get("dir", "")
    if cand and os.path.isdir(os.path.join(root, cand)):
        dir_path = cand
except Exception:
    pass

if not dir_path:
    fallback = os.path.join("plugins", key)
    if os.path.isdir(os.path.join(root, fallback)):
        dir_path = fallback

print(dir_path)
PY
