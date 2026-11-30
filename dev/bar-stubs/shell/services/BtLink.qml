pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function label(d) { return d.name; }
    function batteryLevel(d) { return d.level; }
    function glyphFor(d) { return "bluetooth"; }
    function linkCommand(mac) { Act.note("act pair", mac); return ["true"]; }
}
