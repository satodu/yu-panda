#!/usr/bin/env bash
# Drive the real Dock.qml off screen with its launcher button: all three styles on
# all four edges, hover, click, auto-hide, floating, the music pill and a language
# change, and render each to PNG. The shell's services are replaced by stand-ins
# that only log, and the layer window by a plain item, so nothing is launched.
# Usage: dev/dock-e2e.sh [out-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$(mkdir -p "${1:-${TMPDIR:-/tmp}/yu-dock-preview}" && cd "${1:-${TMPDIR:-/tmp}/yu-dock-preview}" && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
real="${XDG_CONFIG_HOME:-$HOME/.config}/yu-panda"
fingerprint() { { [ -d "$real" ] && find "$real" -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum; } || true; }
before="$(fingerprint)"

# the component as it ships: its styles/ is already inside; the entry is renamed back
cp -r "$here/package/qml/components/dock/yu-dock" "$work/dock"
mv "$work/dock/Main.qml" "$work/dock/Dock.qml"
cp -r "$here/package/qml/components/bar/yu-bar/app/colorschemes" "$work/colorschemes"
cp "$here/dev/dock-e2e.qml" "$work/Driver.qml"
mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/dock/stubs"
echo '{"language":"en"}' > "$work/config/ryoku/shell.json"
echo '{"style":"oriental-brutalismo"}' > "$work/config/yu-panda/style.json"
echo '{"launcherButton":true,"media":true}' > "$work/config/yu-panda/dock.json"

# ── stand-ins for the shell ─────────────────────────────────────────────
stubs="$work/dock/stubs"
{
  for name in Dock Media Music Icons AppLaunch ShellState GlobalStates; do echo "singleton $name $name.qml"; done
  echo "StageFramedLayer StageFramedLayer.qml"
} > "$stubs/qmldir"
singleton() { { printf 'pragma Singleton\nimport QtQuick\nimport Quickshell\nSingleton {\n    id: root\n'; cat; echo '}'; } > "$stubs/$1.qml"; }
singleton Dock <<'QML'
    property string edge: "bottom"
    property var config: ({ size: 44, autohide: false, magnify: true })
    property int apps: 5
    property bool anyFocused: false
    property bool menuOpen: false
    property string menuScreen: ""
    property string activeClass: "app0"
    property var calls: []
    readonly property url icon: "file://" + Quickshell.shellPath("icon.svg")
    function resolvedEdge() { return root.edge; }
    function cfg(key, fallback) { return root.config[key] === undefined ? fallback : root.config[key]; }
    function pinnedOrStarter() { const l = []; for (let i = 0; i < root.apps; i++) l.push("app" + i); return l; }
    function resolve(pins) { return pins; }
    function entryFor(id) { return { name: "Name of " + id }; }
    function iconFor(id) { return root.icon; }
    function countFor(id) { return id === "app0" ? 2 : 0; }
    function activate(id) { root.calls = root.calls.concat(["activate " + id]); }
    function openMenu() { root.calls = root.calls.concat(["menu"]); }
QML
singleton Media <<'QML'
    property bool present: false
    property bool playing: true
    property bool radio: false
    property var player: ({ identity: "Test player", dbusName: "", canTogglePlaying: true, canGoPrevious: true,
        canGoNext: true, canSeek: false })
    function toggle() {}
QML
singleton Music <<'QML'
    property string title: "A song with a rather long title that will not fit"
    property string artist: "An artist"
    property string album: "An album"
    property real duration: 200
    property real position: 61
    function coverFor(player) { return ""; }
    function hold(item, on) {}
    function seek(at) {}
    function stamp(s) { return "0:00"; }
QML
singleton Icons <<'QML'
    function path(name) { return ""; }
QML
singleton AppLaunch <<'QML'
    function run(entry, arg) { console.log("E2E FAIL an app was launched"); }
QML
singleton ShellState <<'QML'
    property QtObject slice: QtObject { property bool launcherOpen: false }
    property var asked: []
    function forScreen(screen) { root.asked = root.asked.concat([screen.name]); return root.slice; }
QML
singleton GlobalStates <<'QML'
    function setDockInset(screen, edge, extent) {}
QML
cat > "$stubs/StageFramedLayer.qml" <<'QML'
import QtQuick

Item {
    id: frame
    property string screenName
    property string edge
    property real restThickness
    property real screenWidth
    property real screenHeight
    property real originX
    property real originY
    readonly property real extent: restThickness
    readonly property var rest: frame
    anchors.fill: parent
    function maskRect(x, y, w, h) { return Qt.rect(x, y, w, h); }
}
QML
printf '%s\n' '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect x="8" y="8" width="48" height="48" rx="12" fill="gray"/></svg>' > "$work/icon.svg"

# The layer window needs Wayland: it becomes a plain item at the same edge, with
# its wiring untouched. There is no compositor to ask about full screen either.
python3 - "$work/dock" <<'PY'
import glob, re, sys
root = sys.argv[1]
for p in glob.glob(root + "/*.qml"):
    s = open(p).read()
    s = s.replace("import shell.services\n", 'import "stubs"\n')
    s = s.replace("import shell.modules.stage.frame\n", "").replace("import stage\n", "")
    open(p, "w").write(s)
# the sound source reads the stand-in Media too, and never the real session bus
p = root + "/styles/MediaSource.qml"
s = open(p).read()
for old, new in (("import shell.services\n", 'import "../stubs"\n'),
                 ("property var all: Mpris.players ? Mpris.players.values : []", "property var all: []")):
    assert s.count(old) == 1, ("MediaSource.qml changed: update dev/dock-e2e.sh", old)
    s = s.replace(old, new)
open(p, "w").write(s)
p = root + "/Dock.qml"
s = open(p).read()
def swap(old, new):
    global s
    assert s.count(old) == 1, ("Dock.qml changed: update dev/dock-e2e.sh", old)
    s = s.replace(old, new)
swap("Wm.outputHasFullscreen(root.screenName)", "false")
start = s.index("    PanelWindow {")
end = s.index("        function maskFor(item, on)")
swap(s[start:end], """    Item {
        id: window
        property QtObject mask
        visible: root.surfaceVisible
        width: root.horizontal ? root.screenWidth : frame.extent
        height: root.horizontal ? frame.extent : root.screenHeight
        x: root.edge === "right" ? root.screenWidth - width : 0
        y: root.edge === "bottom" ? root.screenHeight - height : 0

""")
swap("originX: window.anchors.left ? 0 : screenWidth - window.width", "originX: window.x")
swap("originY: window.anchors.top ? 0 : screenHeight - window.height", "originY: window.y")
open(p, "w").write(s)
PY
cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Ryoku.Ui.Singletons
import "dock" as Yu
import "dock/stubs" as Stub

ShellRoot {
    FloatingWindow {
        implicitWidth: 1920
        implicitHeight: 1080
        Item {
            id: canvas
            width: 1920
            height: 1080
            Rectangle { anchors.fill: parent; color: Tokens.role("surfaceVariant", Tokens.paper) }
            Yu.Dock {
                id: dock
                screen: ({ name: "TEST", width: 1920, height: 1080 })
            }
            Driver { dock: dock; canvas: canvas; apps: Stub.Dock; media: Stub.Media; shellState: Stub.ShellState }
        }
    }
}
QML
log="$work/dock.log"
YU_OUT="$out" XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" \
  QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl \
  timeout -k 3 150 qs -p "$work/shell.qml" >"$log" 2>&1 || true
cp "$log" "$out/dock.log"
status=0
grep -oE 'E2E .*' "$log" | sed 's/\x1b\[[0-9;]*m//g' || true
grep -E 'TypeError|ReferenceError|Unable to assign|Binding loop|\.qml[:\[]' "$log" | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c || true
if ! grep -q 'E2E done' "$log" || grep -qE 'E2E FAIL|TypeError|ReferenceError|Unable to assign|Binding loop' "$log"; then status=1; fi
if [ "$(fingerprint)" = "$before" ]; then echo "ok    real settings unchanged"; else echo "FAIL  real settings changed"; status=1; fi
echo "pictures in $out"
exit $status
