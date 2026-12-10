#!/usr/bin/env bash
# Put all yu-panda products into a ryostore checkout: folders, registry rows and
# packed manifests. Installs nothing and touches nothing outside the checkout.
# Usage: dev/store-pack.sh <ryostore-checkout>
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
copy="$(cd "${1:?usage: dev/store-pack.sh <ryostore-checkout>}" && pwd)"
export PYTHONDONTWRITEBYTECODE=1

pack() {
  python3 "$here/dev/store-entry.py" "$copy" "$1" "$2" >/dev/null
  (cd "$copy" && python3 tools/pack-product.py "$1/$2" >/dev/null)
}
styles_into() {
  mkdir -p "$1"
  cp "$here"/styles/*.qml "$here"/styles/*.js "$here/styles/qmldir" "$1/"
  for style in "$here"/styles/*/Style.qml; do
    name="$(basename "$(dirname "$style")")"
    mkdir -p "$1/$name"
    cp "$style" "$1/$name/"
  done
}
for item in barstyles/yu-bar launchers/yu-launcher docks/yu-dock; do
  category="${item%/*}" id="${item#*/}"
  out="$copy/$item"
  rm -rf "$out"
  mkdir -p "$out"
  for f in "$here/$item"/*; do
    case "$(basename "$f")" in styles|manifest.json) continue ;; esac
    cp -r "$f" "$out/"
  done
  styles_into "$out/styles"
  # Yu Settings travels inside the bar item
  if [ "$id" = yu-bar ]; then "$here/dev/app-stage.sh" "$out/app"; fi
  cp "$here/LICENSE" "$out/LICENSE"
  pack "$category" "$id"
done
rm -rf "$copy/notifications/yu-card"
mkdir -p "$copy/notifications/yu-card"
"$here/dev/notification-stage.sh" yu-card "$copy/notifications/yu-card"
pack notifications yu-card
rm -rf "$copy/osds/yu-osd"
mkdir -p "$copy/osds/yu-osd"
"$here/dev/osd-stage.sh" yu-osd "$copy/osds/yu-osd"
pack osds yu-osd
rm -rf "$copy/sidebars/yu-menu"
mkdir -p "$copy/sidebars/yu-menu"
"$here/dev/sidebar-stage.sh" yu-menu "$copy/sidebars/yu-menu"
pack sidebars yu-menu
# colour schemes carry their rows in the checkout
args=()
for dir in "$here/colorschemes"/*/; do
  name="$(basename "$dir")"
  [ -f "$dir$name.json" ] || continue
  slug="${name,,}"
  args+=("${slug// /-}" "$name")
done
python3 "$here/dev/scheme-rows.py" "$here/colorschemes" "$copy/colorschemes" "${args[@]}" >/dev/null
