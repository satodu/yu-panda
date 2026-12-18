#!/usr/bin/env bash
# Run the dock's real Prefs.qml off screen against temporary settings and check
# that it follows the active style and edits, live. Usage: dev/dock-prefs-e2e.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
real="${XDG_CONFIG_HOME:-$HOME/.config}/yu-panda"
fingerprint() { { [ -d "$real" ] && find "$real" -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum; } || true; }
before="$(fingerprint)"

# the component as it ships: its styles/ is already inside; the entry is renamed back
cp -r "$here/package/qml/components/dock/yu-dock" "$work/dock"
mv "$work/dock/Main.qml" "$work/dock/Dock.qml"
mkdir -p "$work/config/yu-panda"
echo '{"style":"galdr"}' > "$work/config/yu-panda/style.json"
echo '{"floating":true,"media":true,"mystery":7,"styles":{"galdr":{"floating":false},"shizuka":{"decor":false}}}' \
  > "$work/config/yu-panda/dock.json"

cat > "$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import "dock"

ShellRoot {
    id: shell

    readonly property string dir: Quickshell.env("XDG_CONFIG_HOME") + "/yu-panda"
    property int at: 0

    function check(name, ok) { console.log("E2E", ok ? "ok  " : "FAIL", name); }
    function shows(floating, media, decor, button) {
        return shell.prefs.floating === floating && shell.prefs.media === media && shell.prefs.decor === decor
            && shell.prefs.launcherButton === (button === true);
    }
    function write(name, data) {
        writer.path = shell.dir + "/" + name;
        writer.setText(JSON.stringify(data));
    }

    property var prefs: null
    Item { id: host }
    Component { id: dockPrefs; Prefs {} }
    FileView { id: writer; blockWrites: true; printErrors: false }

    readonly property var steps: [
        () => {
            shell.check("the style's own values over the flat ones", shell.shows(false, true, true));
            shell.write("style.json", { style: "shizuka" });
        },
        () => {
            shell.check("a style change applies live", shell.shows(true, true, false));
            shell.write("dock.json", { floating: true, styles: { shizuka: { media: true, floating: false } } });
        },
        () => {
            shell.check("an edit applies live", shell.shows(false, true, true));
            shell.write("dock.json", { floating: true, styles: { shizuka: { media: true, floating: false, launcherButton: true } } });
        },
        () => {
            shell.check("the launcher button is the style's own", shell.shows(false, true, true, true));
            shell.write("style.json", { style: "oriental-brutalismo" });
        },
        () => {
            shell.check("a style without values uses the fallback", shell.shows(true, false, true));
            shell.write("dock.json", "broken");
        },
        () => shell.check("a bad file gives the defaults", shell.shows(false, false, true))
    ]

    // checked in the same turn it is made: a floating dock must not start flush
    Component.onCompleted: {
        shell.prefs = dockPrefs.createObject(host);
        shell.check("right as soon as it is made", shell.shows(false, true, true));
    }

    Timer {
        interval: 900
        repeat: true
        running: true
        onTriggered: {
            if (shell.at < shell.steps.length) {
                shell.steps[shell.at++]();
            } else {
                console.log("E2E done");
                Qt.quit();
            }
        }
    }
}
QML
log="$work/dock.log"
XDG_CONFIG_HOME="$work/config" QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen \
  timeout -k 3 30 qs -p "$work/shell.qml" >"$log" 2>&1 || true
status=0
grep -oE 'E2E .*' "$log" | sed 's/\x1b\[[0-9;]*m//g' || true
if ! grep -q 'E2E done' "$log" || grep -qE 'E2E FAIL|TypeError|ReferenceError|Unable to assign|Binding loop' "$log"; then
  status=1; cat "$log"
fi
if [ "$(fingerprint)" = "$before" ]; then echo "ok    real settings unchanged"; else echo "FAIL  real settings changed"; status=1; fi
exit $status
