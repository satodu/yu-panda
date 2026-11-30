#!/usr/bin/env bash
# Local-only launcher loop: copy a launcher into a ryostore checkout, repack,
# install. Publishes nothing and does not switch the active launcher.
# Usage: dev/launcher-local.sh [id] [remove]
set -euo pipefail

id="${1:-yu-launcher}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"

case "$id" in yu-*) ;; *) echo "launcher ids here start with yu-" >&2; exit 1 ;; esac
[ -d "$store/launchers" ] || { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

if [ "${2:-}" = remove ]; then
  ryostore remove launchers "$id"
  echo "removed $id. To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit 0
fi

src="$here/launchers/$id"
[ -f "$src/Main.qml" ] || { echo "no Main.qml in $src" >&2; exit 1; }

# The packaged folder is rebuilt each time. A launcher may only import inside its
# own folder, so the styles/ link becomes a copy; styles/ stays the only source.
out="$store/launchers/$id"
rm -rf "$out"
mkdir -p "$out"
for f in "$src"/*; do
  case "$(basename "$f")" in styles|manifest.json) continue ;; esac
  cp -r "$f" "$out/"
done
mkdir -p "$out/styles"
cp "$here/styles/YuStyle.qml" "$here/styles/StyleLoader.qml" "$here/styles/MediaSource.qml" "$here/styles/Calm.qml" "$here/styles/qmldir" "$here/styles/prefs.js" "$here/styles/i18n.js" "$out/styles/"
for style in "$here"/styles/*/Style.qml; do
  name="$(basename "$(dirname "$style")")"
  mkdir -p "$out/styles/$name"
  cp "$style" "$out/styles/$name/"
done

# The registry words and licence come from store/; the patch version rises so
# the store offers the change as an update. Test fixtures keep a plain entry.
cp "$here/LICENSE" "$out/LICENSE"
python3 "$here/dev/store-entry.py" "$store" launchers "$id" --bump

(cd "$store" && python3 tools/pack-product.py "launchers/$id")

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

ryostore install launchers "$id"
echo "installed $id. Pick it in Settings -> App Launcher. Log: ~/.local/state/ryoku/surfaces/shell.log"
