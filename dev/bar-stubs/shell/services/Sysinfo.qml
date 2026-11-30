pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property real cpu: 0.12
    property real mem: 0.41
    property real memUsedGiB: 13.1
    property real memTotalGiB: 32
    property bool hasTemp: true
    property real tempC: 48
    property var owners: []
    readonly property bool active: owners.length > 0
    function setActive(owner, on) {
        const rest = owners.filter(o => o !== owner);
        owners = on ? rest.concat([owner]) : rest;
        Act.note("poll sysinfo", owners.length);
    }
}
