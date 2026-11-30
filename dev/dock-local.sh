#!/usr/bin/env bash
# Local-only dock loop: copy a dock into a ryostore checkout, repack, install.
# Publishes nothing. Usage: dev/dock-local.sh <id> [remove]
set -euo pipefail

id="${1:?usage: dev/dock-local.sh <id> [remove]}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"

[ -d "$store/docks" ] || { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

if [ "${2:-}" = remove ]; then
  ryostore remove docks "$id"
  echo "removed $id. To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit 0
fi

src="$here/docks/$id"
[ -f "$src/Dock.qml" ] || src="$here/dev/fixtures/$id"
[ -f "$src/Dock.qml" ] || { echo "no Dock.qml for '$id' in docks/ or dev/fixtures/" >&2; exit 1; }

mkdir -p "$store/docks/$id"
for f in "$src"/*; do
  [ "$(basename "$f")" = manifest.json ] && continue
  cp -r "$f" "$store/docks/$id/"
done

# A dock may only import inside its own folder. One that imports "styles" gets a
# fresh copy of the repo's styles/ in the packaged folder, so styles/ stays the
# only source. The copy is never committed here.
if grep -qsE '^import "styles"' "$src"/*.qml; then
  out="$store/docks/$id/styles"
  rm -rf "$out"
  mkdir -p "$out"
  cp "$here/styles/YuStyle.qml" "$here/styles/StyleLoader.qml" "$here/styles/MediaSource.qml" "$here/styles/Calm.qml" "$here/styles/qmldir" "$here/styles/prefs.js" "$here/styles/i18n.js" "$out/"
  for style in "$here"/styles/*/Style.qml; do
    name="$(basename "$(dirname "$style")")"
    mkdir -p "$out/$name"
    cp "$style" "$out/$name/"
  done
  echo "copied styles/ into docks/$id/styles/"
fi

if [ -f "$here/store/docks/$id.json" ]; then
  cp "$here/LICENSE" "$store/docks/$id/LICENSE"
  python3 "$here/dev/store-entry.py" "$store" docks "$id" --bump
else
# Add the registry entry if missing, otherwise bump the patch version so the
# store offers the change as an update.
python3 - "$store/docks/registry.json" "$id" <<'PY'
import json, sys, datetime
p, id_ = sys.argv[1], sys.argv[2]
d = json.load(open(p))
e = next((x for x in d["docks"] if x["id"] == id_), None)
if e:
    a, b, c = (int(n) for n in e["version"].split("."))
    e["version"] = f"{a}.{b}.{c + 1}"
else:
    d["docks"].append({
        "id": id_, "name": id_, "version": "0.0.1", "path": f"docks/{id_}",
        "author": "local", "upstream": "local", "summary": "Local dock",
        "description": "Local-only dock for testing.", "tags": ["local"],
        "accent": "#e1ded0", "surface": "#191111",
        "preview": "assets/preview.webp", "screenshots": [],
        "manifest": "manifest.json", "manifestSha256": "",
        "lastUpdated": datetime.date.today().isoformat(),
        "official": False, "license": "GPL-3.0-or-later"})
json.dump(d, open(p, "w"), indent=2)
open(p, "a").write("\n")
PY
fi

(cd "$store" && python3 tools/pack-product.py "docks/$id")

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

ryostore install docks "$id"
echo "installed $id. Pick it in Edit desktop -> Dock. Log: qs log -c shell -f"
