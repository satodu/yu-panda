#!/usr/bin/env bash
# Local-only bar loop: copy a bar style into a ryostore checkout, repack,
# install. Publishes nothing and does not switch the active bar.
# Usage: dev/bar-local.sh [id] [remove]
set -euo pipefail

id="${1:-yu-bar}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"
shelljson="${XDG_CONFIG_HOME:-$HOME/.config}/ryoku/shell.json"

active() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("barStyle","orpheus"))' "$shelljson" 2>/dev/null || echo unknown; }

case "$id" in yu-*) ;; *) echo "bar style ids here start with yu-" >&2; exit 1 ;; esac
[ -d "$store/barstyles" ] || { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

if [ "${2:-}" = remove ]; then
  if [ "$(active)" = "$id" ]; then
    echo "$id is the active bar. Switch first: ryoku-shell barstyle qsbar" >&2
    exit 1
  fi
  ryostore remove barstyles "$id"
  echo "removed $id. To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit 0
fi

src="$here/barstyles/$id"
[ -f "$src/Scene.qml" ] || { echo "no Scene.qml in $src" >&2; exit 1; }
before="$(active)"

# The packaged folder is rebuilt each time. A bar style may only import inside
# its own folder, so the styles/ link becomes a copy; styles/ stays the only
# source.
out="$store/barstyles/$id"
rm -rf "$out"
mkdir -p "$out"
for f in "$src"/*; do
  case "$(basename "$f")" in styles|manifest.json) continue ;; esac
  cp -r "$f" "$out/"
done
mkdir -p "$out/styles"
cp "$here"/styles/*.qml "$here"/styles/*.js "$here/styles/qmldir" "$out/styles/"
for style in "$here"/styles/*/Style.qml; do
  name="$(basename "$(dirname "$style")")"
  mkdir -p "$out/styles/$name"
  cp "$style" "$out/styles/$name/"
done

# Yu Settings travels inside this item, so the bar's settings button opens it
# with nothing else to install. Only the bar item carries it.
if [ "$id" = yu-bar ]; then
  "$here/dev/app-stage.sh" "$out/app"
fi

# The registry words and licence come from store/; the patch version rises so
# the store offers the change as an update. Test fixtures keep a plain entry.
cp "$here/LICENSE" "$out/LICENSE"
python3 "$here/dev/store-entry.py" "$store" barstyles "$id" --bump

(cd "$store" && PYTHONDONTWRITEBYTECODE=1 python3 tools/pack-product.py "barstyles/$id")

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

ryostore install barstyles "$id"
after="$(active)"
[ "$before" = "$after" ] || { echo "WARNING: the active bar changed from $before to $after" >&2; exit 1; }
echo "installed $id; the active bar is still $after."
echo "Pick it in Ryoku Settings -> Bar Studio -> BAR STYLE (or: ryoku-shell barstyle $id)."
echo "Switch back: choose QS Bar there (or: ryoku-shell barstyle qsbar)."
echo "Log: ~/.local/state/ryoku/surfaces/shell.log"
