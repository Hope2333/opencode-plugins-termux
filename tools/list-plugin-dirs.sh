#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

root="${1:-$(pwd)}"

python3 - "$root" <<'PY'
import os,sys

root = sys.argv[1]
plugins_dir = os.path.join(root, "plugins")
dirs = []
for name in sorted(os.listdir(plugins_dir)):
    if name.startswith(".") or name == "plugins.json":
        continue
    path = os.path.join(plugins_dir, name)
    if os.path.isdir(path):
        dirs.append(os.path.join("plugins", name))

print(" ".join(dirs))
PY
