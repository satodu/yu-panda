import QtQuick
import QtQuick.Effects
import "shared"
import "shared/parts"

// The session slip: five actions in a row over a dimmed desktop. Keys and the
// pointer drive it; it only reports (step, run, hover, dismiss) and draws what
// the controller sets.
Item {
    id: root
    objectName: "powerSlip"

    required property var look
    property var actions: []
    property int selected: 0
    property real s: 1
    // arrival, 0 to 1, from the window
    property real reveal: 1
    // takes the keys while the slip is up
    property bool live: true

    signal dismiss()
    signal step(int d)
    signal run(int index)
    signal hover(int index)

    readonly property real shown: Math.max(0, Math.min(1, root.reveal))
    readonly property real pad: Math.round(18 * root.s)

    onLiveChanged: if (root.live) keys.forceActiveFocus()
    Component.onCompleted: if (root.live) keys.forceActiveFocus()

    // the dim: a click outside the slip dismisses
    Rectangle {
        anchors.fill: parent
        color: root.look.shade
        opacity: root.shown
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: root.dismiss()
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: root.live
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.dismiss();
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down
                    || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier))) {
                root.step(1);
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab
                    || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                root.step(-1);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.run(root.selected);
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Item {
        id: holder
        width: Math.round(row.implicitWidth + root.pad * 2)
        height: Math.round(title.implicitHeight + row.implicitHeight + root.pad * 2 + Math.round(14 * root.s))
        anchors.centerIn: parent
        // Adwaita's dialog settles from a little smaller; the others fade
        scale: root.look.adw ? 0.94 + 0.06 * root.shown : 1
        opacity: root.look.adw ? root.shown : Math.min(1, root.shown * 1.5)

        // the slip swallows clicks, so only the dim dismisses
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: event => event.accepted = true
        }

        // Brutalismo's hard shadow, offset in the shade colour
        Plate {
            visible: root.look.brutal
            x: Math.round(7 * root.s)
            y: Math.round(7 * root.s)
            width: holder.width
            height: holder.height
            radius: root.look.panelRadius
            fill: root.look.shade
        }
        RectangularShadow {
            visible: root.look.adw || root.look.ink
            anchors.fill: frame
            offset.y: Math.round(10 * root.s)
            blur: Math.round(36 * root.s)
            radius: root.look.panelRadius * root.s
            color: root.look.shade
        }

        Plate {
            id: frame
            width: holder.width
            height: holder.height
            radius: root.look.panelRadius
            chamfer: root.look.galdr ? Math.round(14 * root.s) : 0
            fill: root.look.surface
            stroke: root.look.adw ? "transparent" : root.look.line
            line: root.look.adw ? 0 : 1
        }
        // Galdr's corner brackets
        Mark {
            visible: root.look.galdr
            d: "M-6 16V-6H16M" + (holder.width - 16) + " " + (holder.height + 6) + "H" + (holder.width + 6)
                + "V" + (holder.height - 16)
            stroke: root.look.accent
            line: 1.8
        }

        Meta {
            id: title
            x: root.pad
            y: root.pad
            width: row.implicitWidth
            look: root.look
            label: root.look.tr("Session")
        }

        Row {
            id: row
            x: root.pad
            y: title.y + title.implicitHeight + Math.round(14 * root.s)
            spacing: Math.round(8 * root.s)

            Repeater {
                model: root.actions
                delegate: Choice {
                    required property var modelData
                    required property int index
                    look: root.look
                    s: root.s
                    order: index
                    reveal: root.shown
                    glyph: modelData.glyph
                    label: modelData.label
                    selected: root.selected === index
                    onHovered: root.hover(index)
                    onActivated: root.run(index)
                }
            }
        }
    }
}
