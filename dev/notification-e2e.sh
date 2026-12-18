#!/usr/bin/env bash
# Load the packed notification design off screen over the shell's real Theme,
# Motion and Icons, with a stand-in for the notification service (no server is
# started), click it in every style and render each one.
# Usage: dev/notification-e2e.sh [out-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
shipped="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/shell"
[ -f "$shipped/services/qmldir" ] || { echo "no shell services at $shipped" >&2; exit 1; }
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-card-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-card-preview}" && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
before="$(bar_fingerprint)"
status=0

mkdir -p "$work/card" "$work/runtime"
chmod 700 "$work/runtime"
cp -r "$here/package/qml/components/notification/yu-card/." "$work/card/"
mv "$work/card/Main.qml" "$work/card/Card.qml"
# a copy that follows links, so writing the stand-in cannot reach the shipped file
cp -rL "$shipped" "$work/shell"
for other in "$(dirname "$shipped")"/*/; do
  [ "$(basename "$other")" = shell ] || ln -s "${other%/}" "$work/$(basename "$other")"
done
rm -f "$work/shell/shell.qml"
cat > "$work/shell/services/Notifs.qml" <<'QML'
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property var calls: []
    function note(line) { calls.push(line); }
    function dismiss(n) { note("dismiss " + n.id); }
    function timeLabel(n) { return "now"; }
    function pausePopup(n) { note("pause " + n.id); }
    function resumePopup(n) { note("resume " + n.id); }
}
QML
cp "$here/dev/notification-e2e.qml" "$work/shell.qml"

for style in oriental-brutalismo galdr shizuka adwaita; do
  rm -rf "$work/config" "$work/state"
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/state"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  log="$work/$style.log"
  YU_STYLE="$style" YU_OUT="$out" bar_run "$work" "$log" 30
  clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
  echo "== $style"
  grep -c 'E2E ok' <<<"$clean" | sed 's/$/ checks passed/' || true
  grep -E 'E2E FAIL' <<<"$clean" || true
  trouble="$(grep -E '@card/|card/[A-Za-z/]+\.qml' <<<"$clean" | grep -E "$bar_errors" || true)"
  if [ -n "$trouble" ]; then sort <<<"$trouble" | uniq -c; status=1; fi
  if ! grep -q 'E2E done 0' <<<"$clean"; then status=1; cp "$log" "$out/$style.log"; echo "log: $out/$style.log"; fi
done
if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
