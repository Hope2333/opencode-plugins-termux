#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

root="${1:-$(pwd)}"

python3 - "$root" <<'PY'
import json,os,sys

root = sys.argv[1]
plugins_dir = os.path.join(root, "plugins")
json_path = os.path.join(plugins_dir, "plugins.json")
mapping = {}

if os.path.isfile(json_path):
    data = json.load(open(json_path))
    for key, info in data.get("plugins", {}).items():
        mapping[info.get("dir", "")] = key

for name in sorted(os.listdir(plugins_dir)):
    if name.startswith(".") or name == "plugins.json":
        continue
    path = os.path.join(plugins_dir, name)
    if os.path.isdir(path):
        key = mapping.get(os.path.join("plugins", name), name)
        print(f"{key}\tplugins/{name}")
PY
