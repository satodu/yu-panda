import QtQuick
import "shared"
import "shared/parts"

// One action on the session slip: its glyph over its label. A hover, a click
// and the keys all choose it.
Item {
    id: root

    required property var look
    required property string glyph
    required property string label
    required property bool selected
    property real s: 1
    property int order: 0
    // the slip's arrival, 0 to 1
    property real reveal: 1

    signal hovered()
    signal activated()

    // each choice arrives a beat after the one before it
    readonly property real arrived: Math.max(0, Math.min(1, root.reveal * 1.6 - root.order * 0.1))

    width: Math.round(104 * root.s)
    height: Math.round(92 * root.s)
    opacity: root.arrived
    transform: Translate { y: root.look.brutal ? 0 : Math.round(8 * root.s * (1 - root.arrived)) }

    Plate {
        anchors.fill: parent
        radius: root.look.radius
        chamfer: root.look.galdr ? 8 : 0
        fill: root.selected ? root.look.selectedFill : root.look.raised
        stroke: root.selected ? root.look.selectedLine : "transparent"
        line: root.selected && !root.look.adw ? 1 : 0
    }
    Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(18 * root.s)
        name: root.glyph
        size: Math.round(28 * root.s)
        tone: root.selected ? root.look.selectedText : root.look.text
        weight: root.look.ink ? 1.2 : 1.8
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(12 * root.s)
        width: parent.width - Math.round(10 * root.s)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        maximumLineCount: 1
        text: root.look.caps(root.label)
        color: root.selected ? root.look.selectedText : root.look.muted
        font.family: root.look.family
        font.pixelSize: Math.round(11 * root.s)
        font.weight: root.selected ? root.look.strongWeight : root.look.bodyWeight
        font.letterSpacing: root.look.track
        textFormat: Text.PlainText
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered()
        onClicked: root.activated()
    }
}
