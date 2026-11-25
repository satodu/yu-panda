pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Io
import Quickshell.Services.Notifications
import shell.services
import "../../components"
import "WindowRounding.js" as WindowRounding

// User fork of the shipped NotificationCard (restyled, same API/behaviour):
// solid card in the shell's surface colour (no blur, no gradient), roomy padding, rounder corners, an app
// icon / image avatar, pill action buttons, a primary-coloured countdown and an
// error border for critical urgency. Shared by the popups and the history panel.
Rectangle {
    id: card

    required property var notif
    // The delegate outlives its model entry: every read goes through this.
    function n() { return card.notif || ({}) }
    signal actionInvoked()

    property bool compact: false
    property bool expanded: false
    property bool unifiedFrame: false

    property real us: 1

    property bool ready: false
    Component.onCompleted: {
        card.ready = true;
        if (!WindowRounding.fresh())
            roundingProc.running = true;
    }

    // Corners follow the window rounding set in Ryoku (Hyprland
    // decoration:rounding); 16 until the first read lands.
    property real windowRounding: WindowRounding.value >= 0 ? WindowRounding.value : 16
    Process {
        id: roundingProc
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const v = JSON.parse(this.text || "{}").int;
                    if (typeof v === "number" && v >= 0) {
                        WindowRounding.store(v);
                        card.windowRounding = v;
                    }
                } catch (e) {}
            }
        }
    }

    readonly property real cornerRadius: card.windowRounding * card.us
    readonly property real pad: 14 * card.us
    readonly property real avatarSize: 42 * card.us
    readonly property bool critical: card.n().urgency === NotificationUrgency.Critical
    readonly property color accent: card.critical ? Theme.error : Theme.primary

    readonly property var visibleActions: {
        const all = card.n().actions || [];
        const out = [];
        for (let i = 0; i < all.length; i++)
            if (all[i] && all[i].identifier !== "default" && (all[i].text || "").length > 0)
                out.push(all[i]);
        return out;
    }

    readonly property var defaultAction: {
        const all = card.n().actions || [];
        for (let i = 0; i < all.length; i++)
            if (all[i] && all[i].identifier === "default")
                return all[i];
        return null;
    }

    // Avatar sources: the notification image (a photo, album art) wins; the app
    // icon resolves by name/path, then desktop entry, then lower-cased app name.
    readonly property string imageSource: {
        const img = card.n().image || "";
        if (img.length === 0)
            return "";
        return (img.charAt(0) === "/") ? "file://" + img : img;
    }
    readonly property string iconSource: {
        const n = card.n();
        const tries = [n.appIcon || "", n.desktopEntry || "", (n.appName || "").toLowerCase()];
        for (let i = 0; i < tries.length; i++) {
            if (tries[i].length === 0)
                continue;
            const p = Icons.path(tries[i], true);
            if (p.length > 0)
                return p;
        }
        return "";
    }

    readonly property int compactLines: 2
    readonly property bool showFull: !card.compact || card.expanded
    readonly property bool bodyOverflows: bodyMeasure.lineCount > card.compactLines
    readonly property bool expandable: card.compact && (card.visibleActions.length > 0 || card.bodyOverflows)

    HoverHandler {
        id: cardHover
        onHoveredChanged: {
            if (!card.countingDown || !card.notif) return;
            if (hovered)
                Notifs.pausePopup(card.notif);
            else
                Notifs.resumePopup(card.notif);
        }
    }

    Component.onDestruction: {
        if (cardHover.hovered && card.notif)
            Notifs.resumePopup(card.notif);
    }

    property int lifespanMs: 0
    readonly property bool countingDown: card.lifespanMs > 0 && !card.unifiedFrame
    property real remaining: 1
    NumberAnimation on remaining {
        id: timerAnim
        running: card.countingDown
        paused: cardHover.hovered
        from: 1
        to: 0
        duration: Math.max(1, card.lifespanMs)
        easing.type: Easing.Linear
    }

    radius: card.unifiedFrame ? 0 : card.cornerRadius
    border.width: 0
    color: card.unifiedFrame ? "transparent"
        : Theme.surface
    implicitHeight: Math.max(body.implicitHeight, card.avatarSize) + card.pad * 2
    Behavior on implicitHeight { enabled: card.ready; NumberAnimation { duration: Motion.rowReveal; easing.type: Motion.rowRevealCurve } }

    Text {
        id: bodyMeasure
        visible: false
        width: body.width
        text: card.n().body || ""
        font.family: Theme.fontPrimary
        font.pixelSize: Theme.fontSm * card.us
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
    }

    component HeaderButton: Rectangle {
        id: hb
        property string glyph: ""
        property color activeColor: Theme.onSurface
        property real iconRotation: 0
        signal clicked()

        width: (Theme.iconSm + Theme.paddingSm * 2) * card.us
        height: width
        radius: width / 2
        color: hbHov.hovered
            ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.10)
            : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.rowFade } }

        MaterialIcon {
            anchors.centerIn: parent
            text: hb.glyph
            font.pixelSize: Theme.iconSm * card.us
            color: hbHov.hovered ? hb.activeColor : Theme.onSurfaceVariant
            rotation: hb.iconRotation
            Behavior on rotation { NumberAnimation { duration: Motion.chevronRotate; easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hb.clicked()
            HoverHandler { id: hbHov }
        }
    }

    // Avatar: image, else app icon on a tonal tile, else a bell glyph.
    Item {
        id: avatar
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: card.pad
        width: card.avatarSize
        height: card.avatarSize

        Rectangle {
            id: avatarMask
            anchors.fill: parent
            radius: Math.min(card.avatarSize / 2, card.windowRounding * 0.75 * card.us)
            visible: false
            layer.enabled: true
        }

        Rectangle {
            anchors.fill: parent
            radius: avatarMask.radius
            visible: card.imageSource === ""
            color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.18)
        }

        Image {
            anchors.fill: parent
            visible: card.imageSource !== ""
            source: card.imageSource
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            layer.enabled: visible
            layer.smooth: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: avatarMask }
        }

        Image {
            id: appIconImg
            anchors.centerIn: parent
            width: parent.width * 0.62
            height: width
            visible: card.imageSource === "" && card.iconSource !== "" && status === Image.Ready
            source: card.imageSource === "" ? card.iconSource : ""
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
        }

        MaterialIcon {
            anchors.centerIn: parent
            visible: card.imageSource === "" && !appIconImg.visible
            text: card.critical ? "priority_high" : "notifications"
            fill: 1
            font.pixelSize: parent.width * 0.5
            color: card.accent
        }

        // App badge over a notification image.
        Rectangle {
            visible: card.imageSource !== "" && card.iconSource !== ""
            width: parent.width * 0.44
            height: width
            radius: width / 2
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: -width * 0.2
            anchors.bottomMargin: -width * 0.2
            color: Theme.surfaceContainerHigh
            border.width: Math.max(1, card.us)
            border.color: Theme.surface

            Image {
                anchors.centerIn: parent
                width: parent.width * 0.7
                height: width
                source: parent.visible ? card.iconSource : ""
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }
    }

    Column {
        id: body
        anchors.left: avatar.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: card.pad
        anchors.rightMargin: card.pad
        anchors.topMargin: card.pad - Theme.paddingSm * card.us / 2
        spacing: 6 * card.us

        Item {
            width: parent.width
            height: Math.max(appName.implicitHeight, timeLabel.implicitHeight, btnRow.height)

            Text {
                id: appName
                anchors.left: parent.left
                anchors.right: timeLabel.left
                anchors.rightMargin: Theme.paddingSm * card.us
                anchors.verticalCenter: parent.verticalCenter
                text: card.n().appName || ""
                color: card.accent
                font.family: Theme.fontPrimary
                font.pixelSize: Theme.fontSm * card.us
                font.weight: Font.DemiBold
                font.letterSpacing: 0.3 * card.us
                elide: Text.ElideRight
            }

            Text {
                id: timeLabel
                anchors.right: btnRow.left
                anchors.rightMargin: Theme.paddingSm * card.us
                anchors.verticalCenter: parent.verticalCenter
                text: Notifs.timeLabel(card.notif)
                color: Theme.onSurfaceVariant
                opacity: 0.8
                font.family: Theme.fontPrimary
                font.pixelSize: Theme.fontSm * card.us
            }

            Row {
                id: btnRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                HeaderButton {
                    glyph: "open_in_new"
                    visible: card.defaultAction !== null
                    onClicked: {
                        if (card.defaultAction)
                            card.defaultAction.invoke();
                        card.actionInvoked();
                    }
                }

                HeaderButton {
                    glyph: "expand_more"
                    visible: card.expandable
                    iconRotation: card.expanded ? 180 : 0
                    onClicked: card.expanded = !card.expanded
                }

                HeaderButton {
                    glyph: "close"
                    activeColor: Theme.error
                    onClicked: Notifs.dismiss(card.notif)
                }
            }
        }

        Text {
            width: parent.width
            text: card.n().summary || ""
            color: Theme.onSurface
            font.family: Theme.fontPrimary
            font.pixelSize: Theme.fontMd * card.us
            font.weight: Font.Bold
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }

        Text {
            width: parent.width
            visible: (card.n().body || "").length > 0
            text: card.n().body || ""
            color: Theme.onSurfaceVariant
            font.family: Theme.fontPrimary
            font.pixelSize: Theme.fontSm * card.us
            lineHeight: 1.1
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            maximumLineCount: card.showFull ? 9999 : card.compactLines
            elide: card.showFull ? Text.ElideNone : Text.ElideRight
        }

        Row {
            id: actionRow
            width: parent.width
            topPadding: Theme.paddingSm * card.us / 2
            spacing: Theme.paddingSm * card.us
            visible: card.visibleActions.length > 0 && card.showFull
            opacity: card.showFull ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.rowFade; easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }

            Repeater {
                model: card.visibleActions

                delegate: Rectangle {
                    id: actionBtn
                    required property var modelData
                    required property int index

                    readonly property int count: card.visibleActions.length
                    width: (actionRow.width - actionRow.spacing * (count - 1)) / Math.max(1, count)
                    height: actionLabel.implicitHeight + Theme.paddingSm * 2 * card.us
                    radius: height / 2
                    color: actionHov.hovered ? card.accent
                        : index === 0 ? Theme.secondaryContainer
                        : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.08)

                    Behavior on color { ColorAnimation { duration: Motion.rowFade; easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }

                    Text {
                        id: actionLabel
                        anchors.centerIn: parent
                        width: parent.width - Theme.paddingMd * 2 * card.us
                        horizontalAlignment: Text.AlignHCenter
                        text: actionBtn.modelData.text
                        color: actionHov.hovered ? (card.critical ? Theme.onError : Theme.onPrimary)
                            : actionBtn.index === 0 ? Theme.onSecondaryContainer : Theme.onSurface
                        font.family: Theme.fontPrimary
                        font.pixelSize: Theme.fontSm * card.us
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            actionBtn.modelData.invoke();
                            card.actionInvoked();
                        }
                        HoverHandler { id: actionHov }
                    }
                }
            }
        }
    }

    // Countdown: the accent traces the rounded border and recedes clockwise
    // from the top as the popup's lifespan runs out.
    Canvas {
        id: timerFrame
        anchors.fill: parent
        visible: card.countingDown
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!card.countingDown)
                return;
            const sw = 2 * card.us;
            const o = sw / 2;
            const w = width - sw;
            const h = height - sw;
            const rad = Math.max(0, Math.min(card.radius - o, w / 2, h / 2));
            const perim = 2 * (w - 2 * rad) + 2 * (h - 2 * rad) + 2 * Math.PI * rad;
            const drawn = Math.max(0, Math.min(perim, card.remaining * perim));
            ctx.beginPath();
            ctx.moveTo(o + w / 2, o);
            ctx.lineTo(o + w - rad, o);
            ctx.arcTo(o + w, o, o + w, o + rad, rad);
            ctx.lineTo(o + w, o + h - rad);
            ctx.arcTo(o + w, o + h, o + w - rad, o + h, rad);
            ctx.lineTo(o + rad, o + h);
            ctx.arcTo(o, o + h, o, o + h - rad, rad);
            ctx.lineTo(o, o + rad);
            ctx.arcTo(o, o, o + rad, o, rad);
            ctx.lineTo(o + w / 2, o);
            ctx.lineWidth = sw;
            ctx.strokeStyle = Qt.rgba(card.accent.r, card.accent.g, card.accent.b, 0.9);
            ctx.lineCap = "butt";
            ctx.setLineDash([drawn, perim + 1]);
            ctx.stroke();
        }
        Connections {
            target: card
            function onRemainingChanged() { timerFrame.requestPaint(); }
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()
    }
}
