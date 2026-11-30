import QtQuick
import "../parts"

// The launcher button: the style's mark. A click opens the launcher.
BarItem {
    id: root

    objectName: "launcher"
    panel: "launcher"
    acts: true
    highlight: false
    onActivated: {
        root.desk.controller.close();
        root.backend.openLauncher();
    }

    Item {
        width: root.look.px(32)
        height: root.look.px(32)
        Plate {
            anchors.fill: parent
            anchors.margins: root.look.galdr ? 1 : 0
            visible: !root.look.ink
            radius: root.look.radius
            chamfer: root.look.galdr ? root.look.px(8) : 0
            fill: root.look.galdr ? root.look.accent : "transparent"
            stroke: root.look.accent
            line: root.look.brutal ? 2 : 0
        }
        Text {
            anchors.centerIn: parent
            text: root.look.glyphs.charAt(0)
            color: root.look.galdr ? root.look.surface : root.look.accentText
            font.family: root.look.galdr ? root.look.runes : root.look.serif
            font.pixelSize: root.look.type(root.look.ink ? 26 : 17)
            renderType: root.look.barRender
            font.weight: Font.Bold
        }
    }
}
