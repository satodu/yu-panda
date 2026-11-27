import QtQuick
import Quickshell
import Ryoku.Ui.Singletons

// Yu Panda: standalone window to pick the notification style and colours.
// Run from the repo root: qs -p app/shell.qml
ShellRoot {
    FloatingWindow {
        title: "Yu Panda"
        color: Tokens.paper
        implicitWidth: 520
        implicitHeight: panel.implicitHeight
        minimumSize: Qt.size(520, panel.implicitHeight)

        // Closing the window ends the program. Without this the process stays
        // alive with no window and `qs -n` refuses to open it again.
        onVisibleChanged: if (!visible) Qt.quit()

        Panel {
            id: panel
            anchors.fill: parent
        }
    }
}
