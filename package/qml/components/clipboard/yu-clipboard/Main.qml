import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "shared"

// Yu Clipboard: Ryoku's clipboard history in the active yu-panda style. The
// shell's clipboard host drives it (Super+V); the history is Ryoku's own.
Scope {
    id: root

    // ── the contract the shell's clipboard host drives ──────────────────
    property bool openRequested: false
    // the window stays up while the close animation plays
    property bool mapped: false
    readonly property bool shown: root.mapped
    property string monitor: ""

    function show(mon) {
        root.monitor = mon || "";
        leave.stop();
        root.mapped = true;
        root.openRequested = true;
    }
    function hide() {
        if (!root.openRequested)
            return;
        root.openRequested = false;
        if (appLook.exitMs > 0)
            leave.restart();
        else
            root.mapped = false;
    }
    function toggle(mon) {
        root.openRequested ? root.hide() : root.show(mon);
    }
    function stateDump() {
        return { open: root.openRequested, mapped: root.mapped, style: appLook.style.id };
    }

    // the output the host named, else the focused one
    readonly property var output: {
        const screens = Quickshell.screens;
        const wanted = root.monitor.length > 0 ? root.monitor : Wm.focusedOutput;
        for (let i = 0; i < screens.length; i++)
            if (screens[i].name === wanted)
                return screens[i];
        return screens.length > 0 ? screens[0] : null;
    }

    Timer {
        id: leave
        interval: appLook.exitMs
        onTriggered: root.mapped = false
    }

    Look { id: appLook }

    LazyLoader {
        active: root.mapped && root.output !== null

        PanelWindow {
            screen: root.output
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "clipboard"
            WlrLayershell.keyboardFocus: root.openRequested ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            Panel {
                anchors.fill: parent
                look: appLook
                open: root.openRequested
                onDismiss: root.hide()
            }
        }
    }
}
