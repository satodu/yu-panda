pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function run(action) { Act.note("act session", action); }
}
