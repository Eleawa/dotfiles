#!/usr/bin/env bash
set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell-clip"
HIST_FILE="$CACHE_DIR/history.json"
mkdir -p "$CACHE_DIR"

python3 - "$HIST_FILE" <<'PY'
import sys, os, json

hist_path = sys.argv[1]
raw = sys.stdin.read()
if not raw or not raw.strip():
    sys.exit(0)

# Cap single entry size at 8 KB to keep JSON snappy
entry = raw[:8192]

items = []
if os.path.exists(hist_path):
    try:
        with open(hist_path, "r", encoding="utf-8") as f:
            data = json.load(f)
            if isinstance(data, list):
                items = [x for x in data if isinstance(x, str)]
    except Exception:
        items = []

# Deduplicate & prepend newest, keep last 50
items = [x for x in items if x != entry]
items.insert(0, entry)
items = items[:50]

tmp = hist_path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(items, f, ensure_ascii=False)
os.replace(tmp, hist_path)
PY
