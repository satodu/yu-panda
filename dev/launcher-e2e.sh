#!/usr/bin/env bash
# Drive the real Main.qml off screen with key presses. Nothing is launched: the
# launch calls are replaced by log lines. Settings and usage counts are real
# files in a temporary folder, with per-style options, and the file search looks
# into a temporary home. Usage: dev/launcher-e2e.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
real="${XDG_CONFIG_HOME:-$HOME/.config}/yu-panda"
state="${XDG_STATE_HOME:-$HOME/.local/state}/yu-panda"
fingerprint() { { for d in "$real" "$state"; do [ -d "$d" ] && find "$d" -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum; done; } || true; }
before="$(fingerprint)"
status=0
# a third field is the screen, for a monitor that stands upright
for run in oriental-brutalismo:centered galdr:fullscreen shizuka:centered shizuka:fullscreen adwaita:centered adwaita:fullscreen \
    oriental-brutalismo:fullscreen:1080x1920 galdr:fullscreen:1080x1920 shizuka:fullscreen:1200x1920; do
  IFS=: read -r style mode size <<<"$run"
  size="${size:-1920x1080}"
  wide="${size%x*}" tall="${size#*x}"
  rm -rf "$work/launcher" "$work/config" "$work/state"
  other_style=galdr; [ "$style" = galdr ] && other_style=shizuka
  other_mode=fullscreen; [ "$mode" = fullscreen ] && other_mode=centered
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/home/Documents"
  echo '{"language":"en"}' > "$work/config/ryoku/shell.json"
  : > "$work/home/Documents/fixture first.txt"
  : > "$work/home/Documents/fixture final.md"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  printf '{"mode":"%s","engine":"google","iconSize":"medium","mystery":7,"styles":{"%s":{"mode":"%s"},"%s":{"iconSize":"tiny"}}}\n' \
    "$other_mode" "$style" "$mode" "$other_style" > "$work/config/yu-panda/launcher.json"
  cp -rL "$here/package/qml/components/launcher/yu-launcher" "$work/launcher"
  cp "$here/dev/launcher-e2e.qml" "$work/launcher/Driver.qml"
  python3 - "$work/launcher" <<'PY'
import re, sys
root = sys.argv[1]
def edit(name, old, new):
    p = f"{root}/{name}"; s = open(p).read()
    assert old in s, (name, old); open(p, "w").write(s.replace(old, new, 1))
# The layer surface needs Wayland, so the Stage block is lifted out of Main.qml,
# with its wiring untouched, into a plain item of the test window.
main = f"{root}/Main.qml"; s = open(main).read()
start = s.index("    LazyLoader {")
stage = re.search(r"\n( +)Stage \{.*?\n\1\}", s[start:], re.S).group(0)
s = s[:start] + """    property Item surface
    property var stageObject: null
    onSurfaceChanged: driver.createObject(root.surface, { launcher: root })
    onShownChanged: {
        if (root.shown) {
            root.stageObject = stageComponent.createObject(root.surface);
        } else if (root.stageObject) {
            root.stageObject.destroy();
            root.stageObject = null;
        }
    }
    Component { id: stageComponent""" + stage + """
    }
    Component {
        id: driver
        Driver { session: appSession; prefs: appPrefs }
    }
}
"""
open(main, "w").write(s)
# there is no compositor off screen, and asking it for the focused output aborts
edit("Main.qml", "Wm.focusedOutput", '""')
edit("Session.qml", "AppLaunch.run(app.entry, null);", 'console.log("E2E launch", app.id);')
edit("Session.qml", 'readonly property string home: Quickshell.env("HOME") || ""',
     'readonly property string home: Quickshell.env("YU_HOME")')
edit("Session.qml", 'Spawn.runApp(["xdg-open", target], { label: "yu-launcher" });', 'console.log("E2E open", target);')
PY
  cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "launcher"
ShellRoot {
    Main { id: app }
    FloatingWindow {
        implicitWidth: SCREEN_W
        implicitHeight: SCREEN_H
        Item { id: surface; width: SCREEN_W; height: SCREEN_H }
    }
    Timer {
        interval: 600; running: true
        onTriggered: {
            app.surface = surface;
            app.show("");
        }
    }
    // the driver quits when it is through; this is the backstop
    Timer { interval: 45000; running: true; onTriggered: Qt.quit() }
}
QML
  sed -i "s/SCREEN_W/$wide/g; s/SCREEN_H/$tall/g" "$work/shell.qml"
  log="$work/$style-$mode-$size.log"
  YU_STYLE="$style" YU_MODE="$mode" YU_HOME="$work/home" XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" \
    QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl \
    timeout -k 3 60 qs -p "$work/shell.qml" >"$log" 2>&1 || true
  echo "== $style $mode $size"
  grep -oE 'E2E .*|[A-Za-z/]+\.qml\[[0-9:-]+\]: .*(Error|Unable).*' "$log" | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c || true
  if ! grep -q 'E2E click' "$log" || grep -qE 'E2E FAIL|TypeError|ReferenceError|Unable to assign' "$log"; then status=1; cp "$log" "${TMPDIR:-/tmp}/yu-e2e-$style-$mode-$size.log"; fi
done
if [ "$(fingerprint)" = "$before" ]; then echo "ok    real settings and usage counts unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
