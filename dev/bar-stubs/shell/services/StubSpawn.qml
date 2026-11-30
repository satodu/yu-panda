pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function run(argv) { Act.note("act spawn", argv.join(" ")); }
}
