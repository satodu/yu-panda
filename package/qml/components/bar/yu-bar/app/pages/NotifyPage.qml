import QtQuick
import Ryoku.Ui.Singletons
import "../parts"

// Notificações: a drawn monitor showing where the card and the pill appear, the
// options underneath, and a real test.
Item {
    id: page

    property var look
    property var panel

    implicitHeight: rows.y + rows.height + 24

    // Ryoku's own setting: its notification column reads it, for every monitor
    readonly property string position: String(ShellSettings.get("notifications.notification_position", "Right"))
    function choosePosition(key) { ShellSettings.patch("notifications.notification_position", key, function () {}); }

    // what the test button sends, with the two actions a real app would offer
    readonly property var sample: ({
        id: 1, appName: "Yu Settings", appIcon: "preferences-desktop-theme", desktopEntry: "", image: "",
        summary: page.look.t("Test notification"), body: page.look.t("Current style: %1", [page.look.style.name]), urgency: 1,
        actions: [{ identifier: "open", text: page.look.t("Open") }, { identifier: "later", text: page.look.t("Dismiss") }]
    })
    onSampleChanged: if (real.item) real.item.notif = page.sample
    readonly property string sampleTime: page.look.t("now")
    onSampleTimeChanged: if (real.item) real.item.previewTime = page.sampleTime

    // the card is drawn at this scale on the monitor; the spots share its size
    readonly property real cardScale: 0.72
    readonly property real cardW: real.width * page.cardScale
    readonly property real cardH: Math.max(90, real.height * page.cardScale)
    function spotX(key) {
        return key === "Left" ? 24 : key === "Center" ? (screen.width - page.cardW) / 2 : screen.width - page.cardW - 24;
    }
    function spotY(key) { return key === "BottomRight" ? screen.height - page.cardH - 24 : 26; }

    PageHeader {
        width: parent.width
        look: page.look
        title: page.look.t("Notifications")
        subtitle: page.look.t("The card follows the %1 style.", [page.look.style.name])
    }

    // ── the monitor: the top bar strip, the card and the pill ───────────
    Plate {
        id: screen
        y: 150
        width: parent.width
        height: 330
        look: page.look
        corner: page.look.cardRadius
        // stands in for the desktop, so the borderless card reads against it
        fill: page.look.mix(page.look.surface, page.look.muted, 0.25)

        // the top bar
        Rectangle {
            x: 12
            y: 10
            width: screen.width - 24
            height: 10
            radius: page.look.brutal ? 0 : 5
            color: page.look.alpha(page.look.text, 0.14)
        }

        // the real card, so the preview cannot drift from what pops up
        Loader {
            id: real
            objectName: "notify-preview"
            width: 400
            transformOrigin: Item.TopLeft
            scale: page.cardScale
            x: page.spotX(page.position)
            y: page.spotY(page.position)
            Behavior on x { NumberAnimation { duration: page.look.moveMs; easing.type: page.look.ease } }
            Behavior on y { NumberAnimation { duration: page.look.moveMs; easing.type: page.look.ease } }

            Component.onCompleted: setSource(Qt.resolvedUrl("../preview/modules/notifications/NotificationCard.qml"), {
                preview: true,
                previewTime: page.sampleTime,
                compact: true,
                // opened out, so the action buttons show
                expanded: true,
                lifespanMs: 9000,
                notif: page.sample
            })
        }
        // drawn only: nothing in the preview can be clicked
        MouseArea {
            x: real.x
            y: real.y
            width: page.cardW
            height: page.cardH
            cursorShape: Qt.ArrowCursor
        }
        Label {
            anchors.centerIn: parent
            visible: real.status === Loader.Error
            look: page.look
            color: page.look.muted
            text: page.look.t("Preview unavailable. Run app/install-app.sh.")
            font.pixelSize: 13
        }

        // the four places the card can go; the chosen one is outlined
        Repeater {
            model: ["Left", "Center", "Right", "BottomRight"]

            Pressable {
                id: spot
                required property string modelData

                readonly property bool chosen: page.position === modelData
                objectName: "notify-spot-" + modelData
                x: page.spotX(modelData)
                y: page.spotY(modelData)
                width: page.cardW
                height: page.cardH
                look: page.look
                ringRadius: page.look.cardRadius
                onAct: page.choosePosition(modelData)

                Plate {
                    anchors.fill: parent
                    look: page.look
                    corner: page.look.cardRadius
                    fill: page.look.alpha(page.look.text, spot.hovered ? 0.10 : spot.chosen ? 0.05 : 0)
                    stroke: spot.chosen ? page.look.accentText : page.look.lineStrong
                    line: spot.chosen || spot.hovered ? 1.5 : 0
                }
            }
        }

        // the volume and brightness pill (the yu-osd design), drawn here
        Item {
            id: pill
            objectName: "osd-preview"
            readonly property bool standing: page.panel.osd.position === "side"
            readonly property color ink: page.look.text
            readonly property color level: page.look.galdr || page.look.brutal ? page.look.accent : page.look.text
            readonly property real thick: page.look.adw ? 6 : 5

            width: standing ? 56 : 300
            height: standing ? 150 : 46
            x: standing ? screen.width - width - 22 : (screen.width - width) / 2
            y: standing && page.position !== "BottomRight" ? screen.height - height - 22
                : standing ? 22 : screen.height - height - 22
            Behavior on x { NumberAnimation { duration: page.look.moveMs; easing.type: page.look.ease } }
            Behavior on y { NumberAnimation { duration: page.look.moveMs; easing.type: page.look.ease } }

            // brutalism throws a hard shadow
            Rectangle {
                visible: page.look.brutal
                x: 4
                y: 4
                width: pill.width
                height: pill.height
                color: page.look.text
            }
            Plate {
                anchors.fill: parent
                look: page.look
                corner: page.look.brutal ? 0 : 999
                facet: 8
                fill: page.look.surface
                stroke: page.look.galdr ? page.look.accent : page.look.text
                line: page.look.adw ? 0 : page.look.brutal ? 2 : 1
            }
            // a speaker, drawn
            Poly {
                width: 18
                height: 18
                x: pill.standing ? (pill.width - width) / 2 : 14
                y: pill.standing ? 12 : (pill.height - height) / 2
                d: "M2 7 H5 L9 3.5 V14.5 L5 11 H2 Z M12 6.5 Q14 9 12 11.5 M14.5 4 Q18 9 14.5 14"
                stroke: pill.ink
                line: 1.5
            }
            Rectangle {
                id: track
                readonly property real run: pill.standing ? pill.height - 44 - 34 : pill.width - 44 - 62
                x: pill.standing ? (pill.width - pill.thick) / 2 : 44
                y: pill.standing ? 44 : (pill.height - pill.thick) / 2
                width: pill.standing ? pill.thick : run
                height: pill.standing ? run : pill.thick
                radius: page.look.brutal ? 0 : pill.thick / 2
                color: page.look.alpha(pill.ink, 0.25)
                // 70 per cent, filled from the start (the bottom when standing)
                Rectangle {
                    width: pill.standing ? track.width : track.width * 0.7
                    height: pill.standing ? track.height * 0.7 : track.height
                    y: pill.standing ? track.height * 0.3 : 0
                    radius: track.radius
                    color: pill.level
                }
            }
            Label {
                look: page.look
                text: "70%"
                color: pill.ink
                font.pixelSize: 12
                font.weight: page.look.strongWeight
                x: pill.standing ? (pill.width - width) / 2 : pill.width - width - 14
                y: pill.standing ? pill.height - height - 8 : (pill.height - height) / 2
            }
        }
    }

    // ── the options, as one boxed list ───────────────────────────────────
    // one line of the list: its name and hint on the left, the control on the right
    component Line: Item {
        id: line
        property string title
        property string hint
        property bool divided: false
        default property alias control: slot.data

        width: parent ? parent.width : 0
        height: 64

        Column {
            x: 24
            width: 260
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Label { look: page.look; text: line.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: 15 }
            Label {
                look: page.look
                text: line.hint
                visible: text !== ""
                width: parent.width
                elide: Text.ElideRight
                color: page.look.muted
                font.pixelSize: 12
            }
        }
        Item {
            id: slot
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            width: childrenRect.width
            height: childrenRect.height
        }
        Divider {
            visible: line.divided
            anchors.bottom: parent.bottom
            x: 24
            width: parent.width - 48
            look: page.look
        }
    }

    Card {
        id: rows
        y: screen.y + screen.height + 20
        width: parent.width
        height: list.height
        look: page.look

        Column {
            id: list
            width: parent.width

            Line {
                title: page.look.t("Where it appears")
                divided: true
                Choice {
                    width: 520
                    buttonHeight: 32
                    look: page.look
                    prefix: "notify-position-"
                    options: [
                        { key: "Left", label: page.look.t("Top left") },
                        { key: "Center", label: page.look.t("Top centre") },
                        { key: "Right", label: page.look.t("Top right") },
                        { key: "BottomRight", label: page.look.t("Bottom right") }
                    ]
                    current: page.position
                    onChose: key => page.choosePosition(key)
                }
            }
            // which monitor the card goes to; only with more than one
            Line {
                visible: page.panel.screenNames.length > 1
                title: page.look.t("Monitor")
                hint: page.look.t("The position is the same on every monitor.")
                divided: true
                Choice {
                    width: 520
                    buttonHeight: 32
                    look: page.look
                    prefix: "notify-monitor-"
                    options: [{ key: "", label: page.look.t("All monitors") }]
                        .concat(page.panel.screenNames.map(name => ({ key: name, label: name })))
                    current: page.panel.notifyMonitor
                    onChose: key => page.panel.setNotifyMonitor(key)
                }
            }
            Line {
                title: page.look.t("Volume and brightness pill")
                divided: true
                Choice {
                    width: 260
                    buttonHeight: 32
                    look: page.look
                    prefix: "osd-"
                    options: [
                        { key: "bottom", label: page.look.t("Bottom") },
                        { key: "side", label: page.look.t("Right side") }
                    ]
                    current: page.panel.osd.position
                    onChose: key => page.panel.setOsd("position", key)
                }
            }
            Line {
                title: page.look.t("See the card on screen")
                hint: page.look.t("Sends a notification in the current style.")
                PushButton {
                    id: send
                    objectName: "send-test"
                    width: 244
                    look: page.look
                    text: page.look.t("Send test notification")
                    primary: true
                    armed: !page.panel.notifyBusy
                    onAct: page.panel.sendTestNotification()
                }
            }
        }
    }
}
