import QtQuick
import "lib/hover.js" as Hover

// Which panel is open, with the open and close delays around lib/hover.js.
Item {
    id: root

    property var state: Hover.initial()
    readonly property string open: root.state.open
    readonly property bool pinned: root.state.pinned
    // the bar item each panel hangs under
    property var targets: ({})
    property Item target: null
    // a second click on its item closed a pinned panel
    signal dismissed()

    function apply(next) {
        const before = root.state.open;
        if (next.state.open && (next.state.open !== before || next.state.pinned))
            root.target = root.targets[next.state.open] || root.target;
        root.state = next.state;
        if (!next.state.open)
            root.target = null;
        if (next.openTimer === "start") {
            opening.interval = Hover.openDelay(next.state);
            opening.restart();
        } else if (next.openTimer === "stop") {
            opening.stop();
        }
        if (next.closeTimer === "start")
            closing.restart();
        else if (next.closeTimer === "stop")
            closing.stop();
    }

    function remember(id, item) {
        const next = Object.assign({}, root.targets);
        next[id] = item;
        root.targets = next;
    }

    function enter(id, item) {
        if (!id)
            return;
        root.remember(id, item);
        root.apply(Hover.enterItem(root.state, id));
        // the same panel from another item (a second workspace): follow it
        if (root.open === id && !root.pinned)
            root.target = item;
    }
    function leave(id) {
        if (id)
            root.apply(Hover.leaveItem(root.state, id));
    }
    function click(id, item) {
        if (!id)
            return;
        root.remember(id, item);
        const toggled = root.pinned && root.open === id;
        root.apply(Hover.click(root.state, id));
        if (toggled)
            root.dismissed();
    }
    function enterPanel() { root.apply(Hover.enterPanel(root.state)); }
    function leavePanel() { root.apply(Hover.leavePanel(root.state)); }
    function pin() { root.apply(Hover.pin(root.state)); }
    function close() { root.apply(Hover.close()); }
    function remove(id) { root.apply(Hover.remove(root.state, id)); }

    Timer {
        id: opening
        onTriggered: root.apply(Hover.openElapsed(root.state))
    }
    Timer {
        id: closing
        interval: Hover.CLOSE_DELAY
        onTriggered: root.apply(Hover.closeElapsed(root.state))
    }
}
