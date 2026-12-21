import QtQuick

// One of a few, as a segmented control: a single track, the chosen segment filled.
Item {
    id: root

    property var look
    property var options: []      // [{ key, label }]
    property string current
    // objectName of each segment is this plus its key
    property string prefix
    property real buttonHeight: 40

    signal chose(string key)

    implicitHeight: root.buttonHeight

    // the track
    Plate {
        anchors.fill: parent
        look: root.look
        corner: root.look.adw ? 9 : root.look.ink ? 999 : 0
        facet: 6
        fill: root.look.alpha(root.look.text, 0.08)
        stroke: "transparent"
        line: 0
    }

    Row {
        anchors.fill: parent
        anchors.margins: 3
        spacing: 2

        Repeater {
            model: root.options

            Pressable {
                id: segment
                required property var modelData

                readonly property bool chosen: root.current === modelData.key

                objectName: root.prefix + modelData.key
                width: (root.width - 6 - root.options.length * 2 + 2) / root.options.length
                height: parent.height
                look: root.look
                ringRadius: root.look.adw ? 6 : root.look.ink ? height / 2 : 0
                ringCut: 4
                onAct: root.chose(modelData.key)

                Plate {
                    anchors.fill: parent
                    look: root.look
                    corner: root.look.adw ? 6 : 999
                    facet: 4
                    fill: segment.chosen
                        ? (root.look.adw ? root.look.alpha(root.look.text, 0.16) : root.look.controlFill)
                        : root.look.alpha(root.look.text, segment.hovered ? 0.05 : 0)
                    stroke: "transparent"
                    line: 0
                    Behavior on fill {
                        enabled: !root.look.brutal
                        ColorAnimation { duration: root.look.hoverMs }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    width: parent.width - 12
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 10
                    elide: Text.ElideRight
                    text: root.look.buttonText(modelData.label)
                    textFormat: Text.PlainText
                    color: segment.chosen
                        ? (root.look.adw ? root.look.text : root.look.controlInk)
                        : root.look.muted
                    renderType: root.look.headRender
                    font.family: root.look.buttonFamily
                    font.weight: root.look.buttonWeight
                    font.pixelSize: root.look.buttonSize
                    font.letterSpacing: root.look.galdr ? 0.8 : 0
                }
            }
        }
    }
}
