#!/usr/bin/env bash
# Drive the bar off screen with the pointer and the keyboard, in every style. The
# real Scene.qml, Backend.qml and views run over stand-in services, so nothing on
# the desktop is changed: actions are log lines. Settings are real files in a
# temporary folder. Usage: dev/bar-e2e.sh
#   YU_STYLES="galdr"  narrow the run;  YU_BAR=<dir> drive an installed copy
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
before="$(bar_fingerprint)"
status=0

IFS=' ' read -r -a styles <<<"${YU_STYLES:-oriental-brutalismo galdr shizuka adwaita}"
for style in "${styles[@]}"; do
  bar_stage "$work" "${YU_BAR:-}"
  printf '{"style":"%s"}\n' "$style" > "$work/config/yu-panda/style.json"
  cp "$here/dev/bar-e2e.qml" "$work/bar/Driver.qml"
  # The layer surface needs Wayland, so Scene.qml becomes a plain item with its
  # wiring untouched; the surface's own settings turn into readable properties.
  python3 - "$work/bar" <<'PY'
import re, sys
root = sys.argv[1]
p = f"{root}/Scene.qml"
s = open(p).read()
def sub(old, new):
    global s
    assert s.count(old) == 1, old
    s = s.replace(old, new)
sub("import Quickshell.Wayland\n", "")
sub("PanelWindow {\n", """Item {
    readonly property alias testDesk: desk
    readonly property alias testData: shellData
""")
sub("    screen: win.modelData ?? null\n", "")
sub('    color: "transparent"\n', "")
sub("    anchors { top: true; left: true; right: true }\n", "")
sub("    implicitHeight: win.screen ? win.screen.height : 1080\n", "    width: 1920\n    height: 1080\n")
sub("    exclusionMode: ExclusionMode.Normal\n", "")
sub("    exclusiveZone: desk.reserve\n", "    readonly property int exclusiveZone: desk.reserve\n")
sub("    WlrLayershell.layer: WlrLayer.Top\n", "")
sub("    WlrLayershell.keyboardFocus: desk.wantsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None\n",
    "    readonly property bool takesKeyboard: desk.wantsKeyboard\n")
sub('    WlrLayershell.namespace: "yu-bar"\n', "")
mask = re.search(r"    mask: Region \{\n.*?\n    \}\n", s, re.S).group(0)
items = re.findall(r"item: (desk\.\w+)", mask)
sub(mask, "    readonly property var inputItems: [" + ", ".join(items) + "]\n")
sub("        screen: win.modelData || null\n",
    "        screen: win.modelData || null\n"
    '        topCommand: ["cat", Quickshell.env("YU_TOP")]\n'
    '        routeCommand: ["echo", "[{\\"dev\\":\\"eth0\\",\\"prefsrc\\":\\"192.168.0.12\\"}]"]\n')
sub("import Quickshell\n", "import Quickshell\n")
open(p, "w").write(s)
PY
  cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "bar"
ShellRoot {
    FloatingWindow {
        implicitWidth: 1920
        implicitHeight: 1080
        Item {
            width: 1920; height: 1080
            Scene { id: otherBar; z: -1; x: 4000 }
            Scene { id: firstBar }
        }
    }
    Component { id: driver; Driver { bar: firstBar; second: otherBar } }
    Timer {
        interval: 500; running: true
        onTriggered: {
            firstBar.modelData = { name: "TEST-1", x: 0, y: 0, width: 1920, height: 1080 };
            otherBar.modelData = { name: "TEST-2", x: 1920, y: 0, width: 1920, height: 1080 };
            driver.createObject(firstBar);
        }
    }
}
QML
  log="$work/$style.log"
  YU_STYLE="$style" YU_TOP="$here/dev/fixtures/bar/top.txt" bar_run "$work" "$log" 130
  echo "== $style"
  clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
  grep -c 'E2E ok' <<<"$clean" | sed 's/$/ checks passed/' || true
  grep -E 'E2E FAIL|E2E done' <<<"$clean" || true
  if grep -qE "$bar_errors" <<<"$clean"; then grep -E "$bar_errors" <<<"$clean" | sort | uniq -c | head -20; status=1; fi
  if ! grep -q 'E2E done 0' <<<"$clean" || grep -q 'E2E FAIL' <<<"$clean"; then
    status=1; cp "$log" "${TMPDIR:-/tmp}/yu-bar-e2e-$style.log"; echo "log: ${TMPDIR:-/tmp}/yu-bar-e2e-$style.log"
  fi
done
if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
