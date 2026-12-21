import QtQuick
import Quickshell
import Ryoku.Ui.Singletons
import shell.services
import "shared"

// Yu Power: Lock, Log out, Suspend, Restart and Shut down on one slip over a
// dimmed desktop, in the active yu-panda style. It follows the controller contract
// the shell's power host drives; its window exists only while it is open or closing.
// Lock and Suspend run at once; the other three ask first through the shell.
Scope {
    id: root

    // ── the contract the shell's power host drives ──────────────────────
    property string openMon: ""
    property string drawMon: ""
    readonly property bool open: root.openMon !== ""
    readonly property bool shown: root.open || closing.running

    Look { id: look }

    readonly property var actions: [
        { id: "lock", glyph: "lock", label: look.tr("Lock") },
        { id: "logout", glyph: "logout", label: look.tr("Log out") },
        { id: "suspend", glyph: "moon", label: look.tr("Suspend") },
        { id: "reboot", glyph: "restart", label: look.tr("Restart") },
        { id: "shutdown", glyph: "power", label: look.tr("Shut down") }
    ]
    property int selected: 0

    function focusedMonitor() {
        if (Wm.focusedOutput)
            return Wm.focusedOutput;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }
    function show(mon) {
        closing.stop();
        root.selected = 0;
        root.drawMon = (mon && mon.length) ? mon : root.focusedMonitor();
        root.openMon = root.drawMon;
    }
    function hide() {
        if (!root.open)
            return;
        root.openMon = "";
        closing.restart();
    }
    function toggle(mon) {
        if (root.open)
            root.hide();
        else
            root.show(mon);
    }
    function stateDump() {
        return { open: root.open, monitor: root.openMon, selectedIndex: root.selected };
    }
    function step(d) {
        const n = root.actions.length;
        root.selected = ((root.selected + d) % n + n) % n;
    }
    // the keyboard grab is released on hide, so the action waits a tick for it
    function run(index) {
        const action = root.actions[index];
        if (!action)
            return;
        const mon = root.drawMon;
        root.hide();
        Qt.callLater(function () {
            if (action.id === "lock" || action.id === "suspend")
                SessionActions.run(action.id);
            else
                ShellState.askSessionAction(action.id, mon);
        });
    }

    Timer {
        id: closing
        interval: look.exitMs + 60
    }

    // the window, made only while open or closing (Panel.qml); it is loaded by
    // name so that a host without a layer shell can still load this controller
    Loader {
        id: panel
        active: root.shown
        onActiveChanged: if (panel.active) panel.setSource("Panel.qml", { controller: root })
    }
}
