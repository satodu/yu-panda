#!/usr/bin/env bash
# Local-only sidebar loop: pack sidebars/yu-menu into a ryostore
# checkout and install it. Publishes nothing and does not pick the design.
# Usage: dev/sidebar-local.sh [id] [remove|pack]
#   pack    write the product into the checkout without installing it
set -euo pipefail

id="${1:-yu-menu}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"

case "$id" in yu-*) ;; *) echo "sidebar ids here start with yu-" >&2; exit 1 ;; esac
[ -d "$store/sidebars" ] || { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

if [ "${2:-}" = remove ]; then
  ryostore remove sidebars "$id"
  echo "removed $id. To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit 0
fi

[ -f "$here/sidebars/$id/Sidebar.qml" ] || { echo "no Sidebar.qml in sidebars/$id" >&2; exit 1; }
out="$store/sidebars/$id"
rm -rf "$out"
mkdir -p "$out"
"$here/dev/sidebar-stage.sh" "$id" "$out"
python3 "$here/dev/store-entry.py" "$store" sidebars "$id" --bump
(cd "$store" && PYTHONDONTWRITEBYTECODE=1 python3 tools/pack-product.py "sidebars/$id")
[ "${2:-}" = pack ] && { echo "packed $id into $out"; exit 0; }

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

ryostore install sidebars "$id"
echo "installed $id. Pick it in Settings -> Overlays -> Super+Esc panel."
