#!/usr/bin/env bash
# Load the packed OSD design off screen, drive it as the shell's host would, in
# every style, and render it. Usage: dev/osd-e2e.sh [out-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-osd-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-osd-preview}" && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
before="$(bar_fingerprint)"
status=0

mkdir -p "$work/osd" "$work/runtime"
chmod 700 "$work/runtime"
cp -r "$here/package/qml/components/osd/yu-osd/." "$work/osd/"
mv "$work/osd/Main.qml" "$work/osd/Osd.qml"
cp "$here/dev/osd-e2e.qml" "$work/shell.qml"

for style in oriental-brutalismo galdr shizuka adwaita; do
  rm -rf "$work/config" "$work/state"
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/state"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  printf '{}\n' > "$work/config/yu-panda/osd.json"
  echo '{"language":"en"}' > "$work/config/ryoku/shell.json"
  log="$work/$style.log"
  YU_STYLE="$style" YU_OUT="$out" bar_run "$work" "$log" 40
  clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
  echo "== $style"
  grep -c 'E2E ok' <<<"$clean" | sed 's/$/ checks passed/' || true
  grep -E 'E2E FAIL' <<<"$clean" || true
  trouble="$(grep -E 'osd/[A-Za-z/]+\.qml' <<<"$clean" | grep -E "$bar_errors" || true)"
  if [ -n "$trouble" ]; then sort <<<"$trouble" | uniq -c; status=1; fi
  if ! grep -q 'E2E done 0' <<<"$clean"; then status=1; cp "$log" "$out/$style.log"; echo "log: $out/$style.log"; fi
done
if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
