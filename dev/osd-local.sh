#!/usr/bin/env bash
# Local-only OSD loop: pack osds/yu-osd into a ryostore
# checkout and install it. Publishes nothing and does not pick the design.
# Usage: dev/osd-local.sh [id] [remove|pack]
#   pack    write the product into the checkout without installing it
set -euo pipefail

id="${1:-yu-osd}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"

case "$id" in yu-*) ;; *) echo "OSD ids here start with yu-" >&2; exit 1 ;; esac
[ -d "$store/osds" ] || { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

if [ "${2:-}" = remove ]; then
  ryostore remove osds "$id"
  echo "removed $id. To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit 0
fi

[ -f "$here/osds/$id/Osd.qml" ] || { echo "no Osd.qml in osds/$id" >&2; exit 1; }
out="$store/osds/$id"
rm -rf "$out"
mkdir -p "$out"
"$here/dev/osd-stage.sh" "$id" "$out"
python3 "$here/dev/store-entry.py" "$store" osds "$id" --bump
(cd "$store" && PYTHONDONTWRITEBYTECODE=1 python3 tools/pack-product.py "osds/$id")
[ "${2:-}" = pack ] && { echo "packed $id into $out"; exit 0; }

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

ryostore install osds "$id"
echo "installed $id. Pick it in Settings -> Overlays (Try shows it)."
