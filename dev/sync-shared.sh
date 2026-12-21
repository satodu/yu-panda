#!/usr/bin/env bash
# Keep the copies that travel inside each v2 component in step with their one
# source. A v2 component may only import inside its own folder, so the shared
# code (styles, the bar's Look and parts, the launcher's lib) is copied into
# each consumer and tracked in git, where the store checker can see it.
#
# Sources (edit these only):
#   package/qml/components/bar/yu-bar/{styles,Look.qml,parts,lib}
#   package/qml/components/launcher/yu-launcher/{lib,Look.qml,assets,parts}
#   package/qml/components/dock/yu-dock (parts)   package/data/colorschemes
#   package/qml/components/bar/yu-bar/app/terminal-dark (kitty palettes)
# Usage: dev/sync-shared.sh           write the copies
#        dev/sync-shared.sh --check   fail when a copy has drifted
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sync() { # <package dir>
  local pkg="$1" c="$1/qml/components"
  local bar="$c/bar/yu-bar" styles="$c/bar/yu-bar/styles"
  local app="$c/bar/yu-bar/app" launcher="$c/launcher/yu-launcher" dock="$c/dock/yu-dock"

  copy_styles() { # <out> <drop the sound source: yes|no>
    rm -rf "$1"
    mkdir -p "$1"
    cp "$styles"/*.qml "$styles"/*.js "$styles/qmldir" "$1/"
    local s n
    for s in "$styles"/*/Style.qml; do
      n="$(basename "$(dirname "$s")")"
      mkdir -p "$1/$n"
      cp "$s" "$1/$n/"
    done
    if [ "$2" = yes ]; then
      python3 "$here/dev/readonly-style.py" "$1/YuStyle.qml"
      rm "$1/MediaSource.qml"
      sed -i '/MediaSource/d' "$1/qmldir"
    fi
  }
  copy_bar_parts() { # <shared dir> <part files...>
    local out="$1"; shift
    rm -rf "$out"
    mkdir -p "$out/parts" "$out/lib"
    cp "$bar/Look.qml" "$out/"
    local f
    for f in "$@"; do cp "$bar/parts/$f" "$out/parts/"; done
    cp "$bar/lib/draw.js" "$bar/lib/strings.js" "$out/lib/"
    copy_styles "$out/styles" yes
  }

  # the three that import "styles" next to their entry
  copy_styles "$dock/styles" no
  copy_styles "$launcher/styles" no
  copy_styles "$c/notification/yu-card/styles" yes
  # the two that draw with the bar's look
  copy_bar_parts "$c/osd/yu-osd/shared" Plate.qml Mark.qml Icon.qml Title.qml
  copy_bar_parts "$c/clipboard/yu-clipboard/shared" Plate.qml Mark.qml Title.qml Meta.qml
  copy_bar_parts "$c/powerMenu/yu-power/shared" Plate.qml Mark.qml Icon.qml Title.qml Meta.qml
  # the menu shares the whole bar, minus what a menu has no use for
  rm -rf "$c/sidebar/yu-menu/shared"
  mkdir -p "$c/sidebar/yu-menu/shared"
  (cd "$bar" && tar cf - --exclude=./Main.qml --exclude=./README.md --exclude=./assets \
    --exclude=./bin --exclude=./app .) | (cd "$c/sidebar/yu-menu/shared" && tar xf -)

  # Yu Settings: what the repo used to link, as copies
  copy_styles "$app/styles" no
  copy_styles "$app/preview/styles" no
  rm -rf "$app/launcherlib" "$app/launcherassets" "$app/dockparts" "$app/colorschemes"
  cp -r "$launcher/lib" "$app/launcherlib"
  cp -r "$launcher/assets" "$app/launcherassets"
  cp "$launcher/Look.qml" "$app/BaseLook.qml"
  cp "$launcher/parts/Surface.qml" "$launcher/parts/Poly.qml" "$app/parts/"
  cp -r "$dock" "$app/dockparts"
  rm -f "$app/dockparts/Main.qml" "$app/dockparts/Dock.qml" "$app/dockparts/README.md"
  # the card in the preview imports the preview's own components and styles
  sed -e 's#^import "parts"$#import "../../components"#' -e 's#^import "styles"$#import "../../styles"#' \
    "$c/notification/yu-card/Face.qml" > "$app/preview/modules/notifications/NotificationCard.qml"
  # colour schemes, in the <Name>/<Name>.json shape the app reads
  local j slug name
  for j in "$pkg"/data/colorschemes/yu-*.json; do
    slug="$(basename "$j" .json)"
    name="$(echo "$slug" | tr '-' ' ' | sed -E 's/\b(.)/\u\1/g')"
    mkdir -p "$app/colorschemes/$name"
    cp "$j" "$app/colorschemes/$name/$name.json"
  done
  mkdir -p "$app/colorschemes"
  cp -r "$app/terminal-dark" "$app/colorschemes/terminal-dark"
}

if [ "${1:-}" = --check ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  cp -a "$here/package" "$tmp/package"
  sync "$tmp/package"
  if diff -r "$here/package" "$tmp/package" > "$tmp/diff.txt"; then
    echo "ok: shared copies are in step"
  else
    head -20 "$tmp/diff.txt"
    echo "drift: run dev/sync-shared.sh" >&2
    exit 1
  fi
else
  sync "$here/package"
fi
