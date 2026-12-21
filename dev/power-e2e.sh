#!/usr/bin/env bash
# Load the power slip off screen, drive it as the shell's power host does, in every
# style, and render it. SessionActions and ShellState are stubs in the temporary
# folder: nothing real is locked, suspended, logged out or shut down.
# Usage: dev/power-e2e.sh [out-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-power-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-power-preview}" && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
before="$(bar_fingerprint)"
status=0

mkdir -p "$work/power" "$work/runtime"
chmod 700 "$work/runtime"
cp -r "$here/package/qml/components/powerMenu/yu-power/." "$work/power/"
mv "$work/power/Main.qml" "$work/power/Power.qml"
cp "$here/dev/power-e2e.qml" "$work/shell.qml"

# the stand-in services, with the two session calls only noting what they got
cp -r "$here/dev/bar-stubs/shell" "$work/shell"
cat > "$work/shell/services/SessionActions.qml" <<'QML'
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function run(action) { Act.note("act session", action); }
}
QML
cat > "$work/shell/services/ShellState.qml" <<'QML'
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function askSessionAction(id, mon) { Act.note("act askSessionAction", id, mon); }
}
QML

run_one() { # <style> <language>
  local style="$1" lang="$2" log
  rm -rf "$work/config" "$work/state"
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/state"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  printf '{"language":"%s"}\n' "$lang" > "$work/config/ryoku/shell.json"
  log="$work/$style-$lang.log"
  YU_STYLE="$style" YU_LANG="$lang" YU_OUT="$out" bar_run "$work" "$log" 40
  local clean; clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
  echo "== $style ($lang)"
  grep -c 'E2E ok' <<<"$clean" | sed 's/$/ checks passed/' || true
  grep -E 'E2E FAIL' <<<"$clean" || true
  if ! grep -q 'E2E done 0' <<<"$clean"; then status=1; cp "$log" "$out/$style-$lang.log"; echo "log: $out/$style-$lang.log"; fi
}

for style in oriental-brutalismo galdr shizuka adwaita; do run_one "$style" en; done
run_one adwaita pt_BR

if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
