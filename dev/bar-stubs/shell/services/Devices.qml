pragma Singleton
import QtQuick
import Quickshell

// Two monitors that answer when asked, like Ryoku's brightness service.
Singleton {
    id: root

    property var owners: []
    property bool displaysProbed: false
    property var ddcMonitors: []
    property var ddcLevels: ({})
    property var ddcSettled: ({})
    property var answers: ({ "3": 60, "4": 85 })
    property int backlightPct: -1
    readonly property bool backlightAvailable: root.backlightPct >= 0

    function startProbes(owner) {
        if (root.owners.indexOf(owner) < 0)
            root.owners = root.owners.concat([owner]);
        root.displaysProbed = true;
        if (root.ddcMonitors.length === 0)
            root.ddcMonitors = [{ bus: "3", label: "TEST-1" }, { bus: "4", label: "HDMI-X-9" }];
    }
    function stopProbes(owner) {
        root.owners = root.owners.filter(o => o !== owner);
        if (root.owners.length === 0) {
            root.ddcLevels = ({});
            root.ddcSettled = ({});
        }
    }
    function note(bus, level) {
        const next = Object.assign({}, root.ddcLevels);
        next[bus] = level;
        root.ddcLevels = next;
    }
    function readBrightness(bus) { Qt.callLater(() => root.note(String(bus), root.answers[bus])); }
    function setBrightness(bus, percent) {
        const next = Object.assign({}, root.answers);
        next[bus] = percent;
        root.answers = next;
        root.note(String(bus), percent);
        Act.note("act brightness", bus + " " + percent);
    }
    function setBacklight(percent) {
        root.backlightPct = percent;
        Act.note("act backlight", percent);
    }
}
