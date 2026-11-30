pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property QtObject slice: QtObject {
        property bool barRevealed: true
        property bool launcherOpen: false
        onLauncherOpenChanged: Act.note("act launcherOpen", launcherOpen)
    }
    function forScreen(screen) { return root.slice; }
    function restoreFocus() { Act.note("act restoreFocus"); }
}
