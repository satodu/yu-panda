# Shared by dev/bar-preview.sh and dev/bar-e2e.sh (source it). Lays the bar out
# over the stand-in services in a temporary folder and runs it off screen, cut
# off from the desktop: no shell socket, no session bus, a temporary home for
# settings and state.

# bar_stage <work-dir> [bar-source-dir]
bar_stage() {
  local work="$1" src="${2:-$here/package/qml/components/bar/yu-bar}"
  rm -rf "$work/bar" "$work/shell" "$work/config" "$work/state" "$work/runtime"
  cp -rL "$src" "$work/bar"
  # the entry is Main.qml in the component; the drivers instantiate Scene
  mv "$work/bar/Main.qml" "$work/bar/Scene.qml"
  cp -r "$here/dev/bar-stubs/shell" "$work/shell"
  mkdir -p "$work/config/yu-panda" "$work/config/ryoku" "$work/state/yu-panda" "$work/runtime"
  chmod 700 "$work/runtime"
  printf '{"general":{"clock_format_24_h":true}}\n' > "$work/config/ryoku/shell.json"
  cp "$here/dev/fixtures/bar/phone.json" "$work/config/phone.json"
  printf '{"kitty":9,"chromium":7,"google-chrome":5,"slack":3,"org.kde.kate":2}\n' \
    > "$work/state/yu-panda/launcher-usage.json"
  python3 - "$work/bar/Backend.qml" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
for old, new in (("property var wm: Wm\n", "property var wm: StubWm\n"),
                 ("property var spawn: Spawn\n", "property var spawn: StubSpawn\n"),
                 # never the real session bus: the phone is a fixture, and so
                 # is the file chooser
                 ('property var phoneCommand: ["bash", decodeURIComponent(\n        String(Qt.resolvedUrl("bin/kde-poll.sh")).replace("file://", ""))]\n',
                  'property var phoneCommand: ["sh", "-c", "cat \\"$YU_PHONE\\""]\n'),
                 # never the machine's own batteries
                 ('property var powerDevices: UPower.devices ? UPower.devices.values : []\n',
                  'property var powerDevices: [{ kind: "Mouse", model: "Example Mouse", percentage: 0.52 },\n        { kind: "Keyboard", model: "Example Keys", percentage: 0.9 }]\n'),
                 ('property var fileCommand: ["zenity", "--file-selection", "--multiple", "--separator=\\n"]\n',
                  'property var fileCommand: ["echo", "/tmp/a photo.jpg"]\n')):
    assert s.count(old) == 1, old
    s = s.replace(old, new)
open(p, "w").write(s)
PY
}

# bar_run <work-dir> <log> [seconds]
bar_run() {
  local work="$1" log="$2"
  env -u HYPRLAND_INSTANCE_SIGNATURE -u WAYLAND_DISPLAY \
    DBUS_SESSION_BUS_ADDRESS="${YU_BUS:-disabled:}" XDG_RUNTIME_DIR="$work/runtime" \
    XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" \
    QML_IMPORT_PATH="$work" QML2_IMPORT_PATH="$work" \
    YU_PHONE="$work/config/phone.json" \
    QS_DISABLE_CRASH_HANDLER=1 QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl \
    timeout -k 3 "${3:-40}" qs -p "$work/shell.qml" >"$log" 2>&1 || true
}

# the real settings and state of the owner, to prove a run left them alone
bar_fingerprint() {
  local d
  for d in "${XDG_CONFIG_HOME:-$HOME/.config}/yu-panda" "${XDG_STATE_HOME:-$HOME/.local/state}/yu-panda"; do
    [ -d "$d" ] && find "$d" -type f -print0 | LC_ALL=C sort -z | xargs -0r sha256sum
  done
  sha256sum "${XDG_CONFIG_HOME:-$HOME/.config}/ryoku/shell.json" 2>/dev/null
  return 0
}

# QML trouble in a log
bar_errors='(TypeError|ReferenceError|Unable to assign|Cannot assign|is not a type|failed to load|Error loading|Binding loop|SyntaxError|Cannot read property|is not defined|is not a function|Unable to)'
