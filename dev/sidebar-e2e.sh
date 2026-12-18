#!/usr/bin/env bash
# Load the packed Super+Escape design off screen over the stand-in services, open
# and close it as the shell's host would, in every style, and render it.
# Usage: dev/sidebar-e2e.sh [out-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-sidebar-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-sidebar-preview}" && pwd)"
work="$(mktemp -d)"
stage="$(mktemp -d)"
trap 'rm -rf "$work" "$stage"' EXIT
before="$(bar_fingerprint)"
status=0
cp -r "$here/package/qml/components/sidebar/yu-menu/." "$stage/"
mv "$stage/Main.qml" "$stage/Sidebar.qml"

for style in oriental-brutalismo galdr shizuka adwaita; do
  # the stand-ins replace what the bar's copy would touch on this machine
  bar_stage "$work"
  rm -rf "$work/menu"
  cp -r "$stage" "$work/menu"
  rm -rf "$work/menu/shared"
  mv "$work/bar" "$work/menu/shared"
  # the menu ships the bar without its entry, README, assets, phone reader and settings app
  rm -rf "$work/menu/shared/Scene.qml" "$work/menu/shared/assets" "$work/menu/shared/bin" "$work/menu/shared/app"
  cp "$here/dev/sidebar-e2e.qml" "$work/shell.qml"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  echo '{"language":"en"}' > "$work/config/ryoku/shell.json"
  log="$work/$style.log"
  YU_STYLE="$style" YU_OUT="$out" bar_run "$work" "$log" 40
  clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
  echo "== $style"
  grep -c 'E2E ok' <<<"$clean" | sed 's/$/ checks passed/' || true
  grep -E 'E2E FAIL' <<<"$clean" || true
  trouble="$(grep -E 'menu/[A-Za-z/]+\.qml' <<<"$clean" | grep -E "$bar_errors" || true)"
  if [ -n "$trouble" ]; then sort <<<"$trouble" | uniq -c; status=1; fi
  if ! grep -q 'E2E done 0' <<<"$clean"; then status=1; cp "$log" "$out/$style.log"; echo "log: $out/$style.log"; fi
done
if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
