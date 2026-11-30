pragma Singleton
import QtQuick
import Quickshell

// What the stand-ins were asked to do. Nothing real happens: an action is a
// line here and in the log.
Singleton {
    id: root
    property var entries: []
    function note() {
        const line = Array.prototype.slice.call(arguments).join(" ");
        root.entries.push(line);
        console.log("E2E", line);
    }
}
