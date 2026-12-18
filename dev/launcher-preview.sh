#!/usr/bin/env bash
# Render the launcher off screen to PNG files, without installing it or touching
# the desktop. Colours are those of the active Ryoku scheme.
# Usage: dev/launcher-preview.sh [out-dir]
#   YU_OWN_SCHEME=1  paint each style with its colorschemes/ file (dark block)
#   YU_STYLES="galdr"  YU_MODES="centered"  YU_QUERIES="|fi"  narrow the run
#   YU_LANG=pt_BR  draw in that language instead of Ryoku's
#   YU_SIZE=1080x1920  another screen, here one standing upright
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-launcher-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-launcher-preview}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp -rL "$here/package/qml/components/launcher/yu-launcher" "$work/launcher"
cp "$here/dev/launcher-preview.qml" "$work/shell.qml"

IFS=' ' read -r -a styles <<<"${YU_STYLES:-oriental-brutalismo galdr shizuka adwaita}"
IFS=' ' read -r -a modes <<<"${YU_MODES:-centered fullscreen}"
IFS='|' read -r -a queries <<<"${YU_QUERIES:-_|fi}"
for style in "${styles[@]}"; do
  for mode in "${modes[@]}"; do
    for query in "${queries[@]}"; do
      [ "$query" = _ ] && query=""
      name="$style-$mode${query:+-search}"
      scheme=""
      if [ -n "${YU_OWN_SCHEME:-}" ]; then
        for f in "$here/package/qml/components/bar/yu-bar/app/colorschemes"/*/*.json; do
          case "$(echo "$(basename "$f" .json)" | tr 'A-Z ' 'a-z-')" in "yu-$style") scheme="$f" ;; esac
        done
      fi
      YU_SCHEME="$scheme" YU_STYLE="$style" YU_MODE="$mode" YU_QUERY="$query" YU_OUT="$out/$name.png" \
        QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl timeout 25 qs -p "$work/shell.qml" >"$out/$name.log" 2>&1 || true
      if [ -f "$out/$name.png" ]; then echo "ok    $out/$name.png"; else echo "FAIL  $out/$name.log"; fi
    done
  done
done
