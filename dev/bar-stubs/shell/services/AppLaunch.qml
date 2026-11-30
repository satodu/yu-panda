pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function run(entry, action) { Act.note("act launch", entry ? entry.id : ""); }
}
