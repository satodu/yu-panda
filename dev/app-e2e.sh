#!/usr/bin/env bash
# Drive the real app/shell.qml off screen. It clicks through every page, checks
# the files it writes and renders every page in every style, in English and in
# Portuguese, to PNG. Settings,
# state and pictures are temporary, and ryoku-shell, notify-send and pkill are
# replaced by stand-ins that only log. Usage: [STAGED=1] dev/app-e2e.sh [out-dir]
# STAGED=1 runs the app as app-stage.sh copies it for the bar item.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-app-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-app-preview}" && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
real="${XDG_CONFIG_HOME:-$HOME/.config}/yu-panda"
fingerprint() { { [ -d "$real" ] && find "$real" -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum; } || true; }
before="$(fingerprint)"

mkdir -p "$work/bin" "$work/home/Pictures"
for tool in ryoku-shell notify-send pkill; do
  printf '#!/bin/sh\necho "%s $*" >> "%s"\n' "$tool" "$work/calls.log" > "$work/bin/$tool"
  chmod +x "$work/bin/$tool"
done
sample="$here/design/previews/yu-settings/shizuka-dock.png"
[ -f "$sample" ] || sample="$(find "$here" -name '*.png' -print -quit)"
cp "$sample" "$work/home/Pictures/sample picture.png"
cp "$sample" "$work/home/Pictures/other.png"
url="file://$work/home/Pictures/sample%20picture.png"

status=0
for job in checks render; do
  # a copy of the repo's parts with the links kept, laid out as the real thing
  rm -rf "$work/repo" "$work/config" "$work/state"
  mkdir -p "$work/repo"
  if [ -n "${STAGED:-}" ]; then
    # as it travels inside the bar item: plain files, nothing else of the repo
    "$here/dev/app-stage.sh" "$work/repo/app"
  else
    cp -a "$here/app" "$here/styles" "$here/launchers" "$here/docks" "$here/colorschemes" "$here/notifications" "$work/repo/"
  fi
  cp "$here/dev/app-e2e.qml" "$work/repo/app/Driver.qml"
  # the app's own entry file, with only the driver added beside its panel
  python3 - "$work/repo/app/shell.qml" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "        Panel {\n            id: panel\n            anchors.fill: parent\n        }\n"
assert s.count(old) == 1, "shell.qml changed: update dev/app-e2e.sh"
open(p, "w").write(s.replace(old, old + "        Driver { target: panel }\n"))
PY
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku"
  echo '{"language":"en"}' > "$work/config/ryoku/shell.json"
  cfg="$work/config/yu-panda"
  if [ "$job" = checks ]; then
    echo '{"style":"galdr"}' > "$cfg/style.json"
    printf '{"engine":"google","mode":"fullscreen","image":"%s","iconSize":"tiny","mystery":7}\n' "$url" > "$cfg/launcher.json"
  else
    echo '{"style":"oriental-brutalismo"}' > "$cfg/style.json"
    echo '{"useStyleColors":false}' > "$cfg/app.json"
    printf '{"engine":"google","mode":"fullscreen","image":"%s","iconSize":"small","decor":false}\n' "$url" > "$cfg/launcher.json"
  fi
  echo '{"floating":true,"media":true,"decor":true}' > "$cfg/dock.json"
  [ "$job" = checks ] && echo '{"format":"islands","stats":false,"mystery":3}' > "$cfg/bar.json"
  log="$work/$job.log"
  YU_JOB="$job" YU_OUT="$out" YU_HOME="$work/home" PATH="$work/bin:$PATH" \
    XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" \
    QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl \
    timeout -k 3 150 qs -p "$work/repo/app/shell.qml" >"$log" 2>&1 || true
  cp "$log" "$out/$job.log"
  echo "== $job"
  grep -oE 'E2E .*' "$log" | sed 's/\x1b\[[0-9;]*m//g' || true
  grep -E 'TypeError|ReferenceError|Unable to assign|Binding loop|\.qml[:\[]' "$log" | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c || true
  if ! grep -q 'E2E done' "$log" || grep -qE 'E2E FAIL|TypeError|ReferenceError|Unable to assign|Binding loop' "$log"; then status=1; fi
  if [ "$job" = checks ]; then
    expected="$(printf '%s\n' 'ryoku-shell theme yu-galdr' 'ryoku-shell theme Wallpaper' \
      'notify-send -a Yu Settings Test notification Current style: Galdr' \
      'notify-send -a Yu Settings Notificação de teste Estilo atual: Galdr' 'ryoku-shell theme yu-shizuka')"
    # the real notification card asks the shell for its icon index, which only reads
    if [ "$(grep -vxE 'ryoku-shell icons|pkill -USR1 -x kitty' "$work/calls.log" 2>/dev/null)" = "$expected" ]; then
      echo "E2E ok   only the expected commands ran"
    else
      echo "E2E FAIL commands run:"; cat "$work/calls.log" 2>/dev/null || true; status=1
    fi
  fi
done

if [ "$(fingerprint)" = "$before" ]; then echo "ok    real settings unchanged ($real)"; else echo "FAIL  real settings changed"; status=1; fi
echo "pictures in $out"
exit $status
