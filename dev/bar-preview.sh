#!/usr/bin/env bash
# Render the bar and every panel off screen to PNG files, over stand-in services:
# nothing is installed and the desktop is not touched.
# Usage: dev/bar-preview.sh [out-dir]
#   YU_STYLES="galdr"      narrow the run
#   YU_LANG=en             language of the text (default pt_BR, as the design)
#   YU_HEIGHT=60           another bar height
#   YU_NET=ethernet        a wired machine without Wi-Fi
#   YU_BAR=<dir>           render another copy of the bar (an installed one)
#   YU_LIVE_SCHEME=1       the default Ryoku scheme, not app/colorschemes/
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
out="${1:-${TMPDIR:-/tmp}/yu-bar-preview}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
status=0

IFS=' ' read -r -a styles <<<"${YU_STYLES:-oriental-brutalismo galdr shizuka adwaita}"
for style in "${styles[@]}"; do
  bar_stage "$work" "${YU_BAR:-}"
  cp "$here/dev/bar-preview.qml" "$work/shell.qml"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  scheme=""
  if [ -z "${YU_LIVE_SCHEME:-}" ]; then
    for f in "$here/package/qml/components/bar/yu-bar/app/colorschemes"/*/*.json; do
      case "$(basename "$f" .json | tr 'A-Z ' 'a-z-')" in "yu-$style") scheme="$f" ;; esac
    done
  fi
  log="$out/$style.log"
  YU_STYLE="$style" YU_SCHEME="$scheme" YU_OUT="$out" YU_TOP="$here/dev/fixtures/bar/top.txt" \
    bar_run "$work" "$log" 60
  for name in full islands islands-panel inplace models panels show leaving; do
    if [ -f "$out/$style-$name.png" ]; then echo "ok    $out/$style-$name.png"; else echo "FAIL  $style-$name ($log)"; status=1; fi
  done
  if grep -qE "$bar_errors" "$log"; then
    echo "QML trouble in $log:"; grep -E "$bar_errors" "$log" | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | head -30; status=1
  fi
done
exit $status
