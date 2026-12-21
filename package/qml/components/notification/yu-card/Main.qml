import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io

// Yu Card for RyoStore: the shell's notification host creates one for each
// popup. Face.qml is the repo's notifications/NotificationCard.qml, copied here
// by dev/notification-local.sh, so the card has one source.
Item {
    id: root

    required property var notification
    property real us: 1
    property int lifespanMs: 0
    property string position: "Right"
    property bool showImages: true

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/yu-panda"
    // the monitor the cards go to, from notify.json: "" or missing is every monitor
    property string monitor: ""
    // a monitor that is not plugged in shows the card everywhere, so none is lost
    readonly property bool shownHere: root.monitor === "" || Screen.name === root.monitor
        || !Quickshell.screens.some(s => s.name === root.monitor)

    implicitHeight: root.shownHere ? face.implicitHeight : 0

    FileView {
        id: file
        path: root.dir + "/notify.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.monitor = String(JSON.parse(file.text()).monitor || "");
            } catch (e) {
                root.monitor = "";
            }
        }
        onLoadFailed: root.monitor = ""
    }

    Face {
        id: face
        objectName: "face"
        width: root.width
        visible: root.shownHere
        notif: root.notification
        hosted: true
        compact: true
        us: root.us
        lifespanMs: root.lifespanMs
        showImages: root.showImages
        transformOrigin: root.position === "Left" ? Item.TopLeft
            : root.position === "Center" ? Item.Top : Item.TopRight
    }
}
