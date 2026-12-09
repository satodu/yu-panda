#!/usr/bin/env bash
# Local-only colour-scheme loop: copy a scheme into a ryostore checkout, upsert
# its registry row, install. Publishes nothing and applies no theme.
# Usage: dev/scheme-local.sh <id|all> [remove]
set -euo pipefail

usage="usage: dev/scheme-local.sh <id|all> [remove]"
target="${1:?$usage}"
action="${2:-}"
[ $# -le 2 ] && { [ -z "$action" ] || [ "$action" = remove ]; } || { echo "$usage" >&2; exit 2; }

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The id is the folder name in lower case, spaces turned into dashes.
declare -A names=()
ids=()
for dir in "$here/colorschemes"/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  [ -f "$dir$name.json" ] || continue
  slug="${name,,}"
  slug="${slug// /-}"
  names[$slug]="$name"
  ids+=("$slug")
done

if [ "$target" != all ]; then
  [[ "$target" =~ ^[a-z0-9-]+$ ]] && [ -n "${names[$target]:-}" ] ||
    { echo "no scheme '$target' in colorschemes/ (have: ${ids[*]:-none})" >&2; exit 1; }
  ids=("$target")
fi
[ ${#ids[@]} -gt 0 ] || { echo "no schemes in colorschemes/" >&2; exit 1; }

if [ "$action" = remove ]; then
  failed=0
  for id in "${ids[@]}"; do
    if ryostore remove colorschemes "$id"; then
      echo "removed $id"
    else
      echo "could not remove $id" >&2
      failed=1
    fi
  done
  echo "To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit "$failed"
fi

store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"
[ -f "$store/colorschemes/registry.json" ] ||
  { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

# Colour schemes are not packed products and their rows carry no version: the
# row embeds the dark/light blocks, so it is rewritten in place on every run.
# Every scheme is parsed before anything is written to the checkout.
args=()
for id in "${ids[@]}"; do args+=("$id" "${names[$id]}"); done
python3 "$here/dev/scheme-rows.py" "$here/colorschemes" "$store/colorschemes" "${args[@]}"

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

for id in "${ids[@]}"; do
  ryostore install colorschemes "$id"
  echo "installed $id"
done
echo "Nothing was applied. Pick a scheme with Super+W, or: ryoku-shell theme <id>"
echo "Back to wallpaper colours: ryoku-shell theme Wallpaper"
