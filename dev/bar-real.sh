#!/usr/bin/env bash
# Load a copy of the bar over the shell's REAL services, to catch what stand-ins
# cannot: a member that changed type, a service that no longer loads. It runs off
# screen and cut off from the desktop (stand-in shell socket, empty session bus,
# temporary settings), opens every panel and presses nothing. Stand-ins remain for
# notifications (no notification server is started), audio (no PipeWire here) and
# the window manager (it needs a Wayland compositor). The menu reads, and only
# reads, the monitors' brightness.
# Usage: dev/bar-real.sh [bar-dir]
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$here/dev/bar-harness.sh"
shipped="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/shell"
[ -f "$shipped/services/qmldir" ] || { echo "no shell services at $shipped" >&2; exit 1; }
work="$(mktemp -d)"
bus=""
daemon=""
trap '[ -z "$daemon" ] || kill "$daemon" 2>/dev/null || true; [ -z "$bus" ] || kill "$bus" 2>/dev/null || true; if [ -n "${KEEP:-}" ]; then echo "kept $work"; else rm -rf "$work"; fi' EXIT
before="$(bar_fingerprint)"
status=0

bar_stage "$work" "${1:-}"
# bar_stage points Backend.qml at the stand-in window manager: the real facade
# needs a Wayland compositor
rm -rf "$work/shell"
# a copy that follows links, so writing the stand-in cannot reach the shipped file
cp -rL "$shipped" "$work/shell"
for other in "$(dirname "$shipped")"/*/; do
  [ "$(basename "$other")" = shell ] || ln -s "${other%/}" "$work/$(basename "$other")"
done
rm -f "$work/shell/shell.qml" "$work/shell/services/Notifs.qml" "$work/shell/services/Audio.qml"
cp "$here/dev/bar-stubs/shell/services"/{Notifs,Audio,Act,StubWm,StubSpawn}.qml "$work/shell/services/"
printf 'singleton %s %s.qml\n' Act Act StubWm StubWm StubSpawn StubSpawn >> "$work/shell/services/qmldir"
# the brightness service listens to the real window manager facade for hotplug
sed -i 's/target: Wm$/target: null/' "$work/shell/services/Devices.qml"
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
            Backend { id: facts; screen: ({ name: "TEST-1", x: 0, y: 0, width: 1920, height: 1080 }) }
            Look { id: style }
            Prefs { id: settings }
            Desk { id: desk; anchors.fill: parent; backend: facts; look: style; options: settings.value }
        }
    }
    property var panels: ["clock", "media", "system", "sound", "bluetooth", "network", "notifications",
        "power", "launcher", "workspace", "window", "phone", "menu", "brightness"]
    property int at: 0
    Timer {
        interval: 900; running: true; repeat: true
        onTriggered: {
            if (at >= panels.length) {
                console.log("REAL cpu", facts.cpu > 0, "memory", facts.memoryTotal > 0, "processes", facts.processes.length,
                    "address", facts.address !== "", "bluetooth", facts.bluetoothAvailable);
                console.log("REAL done");
                Qt.quit();
                return;
            }
            const id = panels[at++];
            desk.controller.close();
            desk.controller.click(id, null);
            console.log("REAL panel", id, desk.panelFrame.body !== null);
        }
    }
}
QML
# a session bus of its own, empty and unable to start anything: Quickshell's
# media service needs one to load
cat > "$work/bus.conf" <<XML
<busconfig>
  <type>session</type>
  <listen>unix:dir=$work</listen>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
XML
mapfile -t started < <(dbus-daemon --config-file="$work/bus.conf" --fork --print-address=1 --print-pid=1)
bus="${started[1]}"
python3 -I "$here/dev/fixtures/bar/daemon.py" "$work/runtime/ryoku-shell.sock" > "$work/daemon.log" 2>&1 &
daemon=$!
for _ in $(seq 1 100); do [ -S "$work/runtime/ryoku-shell.sock" ] && break; timeout 0.1 tail -f /dev/null || true; done
log="$work/real.log"
YU_BUS="${started[0]}" bar_run "$work" "$log" 40
clean="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
grep -E 'REAL ' <<<"$clean" || true
# only trouble from the bar's own files counts: the shell's services complain
# about the desktop they cannot reach here
trouble="$(grep -E '@bar/|bar/[A-Za-z/]+\.qml' <<<"$clean" | grep -E "$bar_errors" || true)"
if [ -n "$trouble" ]; then sort <<<"$trouble" | uniq -c; status=1; fi
# the bar presses nothing, so only the services' own start-up calls may arrive,
# and the calendar panel asking for the holidays
echo "daemon calls: $(sort "$work/daemon.log" | uniq -c | tr -s ' \n' ' ')"
if grep -vE '^CALL (weather|calendar)\.configure$' "$work/daemon.log" | grep -q .; then status=1; fi
if ! grep -q 'REAL done' <<<"$clean" || grep -q 'REAL panel .* false' <<<"$clean"; then
  status=1; cp "$log" "${TMPDIR:-/tmp}/yu-bar-real.log"; echo "log: ${TMPDIR:-/tmp}/yu-bar-real.log"
fi
if [ "$(bar_fingerprint)" = "$before" ]; then echo "ok    real settings, state and shell.json unchanged"; else echo "FAIL  real files changed"; status=1; fi
exit $status
