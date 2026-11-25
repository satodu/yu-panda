pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Services.Notifications
import shell.services
import "../../components"
import "../../styles"

// User fork of the shipped NotificationCard (same API/behaviour), restyled and
// driven by the active yu-panda style (YuStyle.current): corner radius, border,
// hard/soft shadow, padding, gap, type (weight, letter-spacing, casing),
// countdown/indicator and motion all come from the style. Colours come from
// YuStyle.accent / YuStyle.surface / YuStyle.colorFor() and Theme. Shared by
// the popups and the history panel.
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
    Component.onCompleted: card.ready = true

    // Shape numbers only, used if the style object is missing (never colours).
    QtObject {
        id: fallbackStyle
        readonly property int radius: 16
        readonly property int radiusSmall: 12
        readonly property int borderWidth: 0
        readonly property int shadowLevel: 0
        readonly property int padding: 28
        readonly property int gap: 16
        readonly property real iconScale: 1.0
        readonly property string fontFamily: ""
        readonly property int fontWeight: 500
        readonly property real letterSpacing: 0.3
        readonly property bool uppercaseLabels: false
        readonly property real motionScale: 1.0
        readonly property string indicator: "ink"
    }
    readonly property var st: YuStyle.current || fallbackStyle

    // Style to card scale: the contract numbers are sized for docks, so the
    // card takes half of padding and gap.
    readonly property real cornerRadius: card.st.radius * card.us
    readonly property real smallRadius: card.st.radiusSmall * card.us
    readonly property real pad: card.st.padding * 0.5 * card.us
    readonly property real gap: card.st.gap * 0.5 * card.us
    readonly property real avatarSize: 42 * card.st.iconScale * card.us
    readonly property real borderW: card.st.borderWidth * card.us
    readonly property string family: card.st.fontFamily.length > 0 ? card.st.fontFamily : Theme.fontPrimary
    readonly property bool critical: card.n().urgency === NotificationUrgency.Critical
    readonly property color accent: card.critical ? Theme.error
        : (YuStyle.current ? YuStyle.accent : Theme.primary)
    readonly property color surfaceColor: YuStyle.current ? YuStyle.surface : Theme.surface
    readonly property color lineColor: card.critical ? Theme.error : YuStyle.colorFor("outline")

    // Motion: Motion.* already carries the shell speed; the style scales it.
    function ms(d) { return Math.round(d * card.st.motionScale); }
    // Labels and tags follow the style's casing.
    function lab(s) { return card.st.uppercaseLabels ? String(s).toUpperCase() : String(s); }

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
    border.width: card.unifiedFrame ? 0 : card.borderW
    border.color: card.lineColor
    color: card.unifiedFrame ? "transparent" : card.surfaceColor
    implicitHeight: Math.max(body.implicitHeight, card.avatarSize) + card.pad * 2
    Behavior on implicitHeight { enabled: card.ready; NumberAnimation { duration: card.ms(Motion.rowReveal); easing.type: Motion.rowRevealCurve } }

    // Shadow: level 2 is a hard offset block, level 1 a faint short offset.
    // Drawn behind the card, outside its bounds.
    Rectangle {
        z: -1
        visible: !card.unifiedFrame && card.st.shadowLevel > 0
        x: card.st.shadowLevel >= 2 ? 4 * card.us : 0
        y: card.st.shadowLevel >= 2 ? 4 * card.us : 2 * card.us
        width: card.width
        height: card.height
        radius: card.radius
        color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, card.st.shadowLevel >= 2 ? 0.45 : 0.15)
    }

    Text {
        id: bodyMeasure
        visible: false
        width: body.width
        text: card.n().body || ""
        font.family: card.family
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
        radius: Math.min(width / 2, card.smallRadius)
        color: hbHov.hovered
            ? Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.10)
            : "transparent"
        Behavior on color { ColorAnimation { duration: card.ms(Motion.rowFade) } }

        MaterialIcon {
            anchors.centerIn: parent
            text: hb.glyph
            font.pixelSize: Theme.iconSm * card.us
            color: hbHov.hovered ? hb.activeColor : Theme.onSurfaceVariant
            rotation: hb.iconRotation
            Behavior on rotation { NumberAnimation { duration: card.ms(Motion.chevronRotate); easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }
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
            radius: Math.min(card.avatarSize / 2, card.smallRadius)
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
            radius: Math.min(width / 2, card.smallRadius)
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: -width * 0.2
            anchors.bottomMargin: -width * 0.2
            color: Theme.surfaceContainerHigh
            border.width: Math.max(1, card.us)
            border.color: card.surfaceColor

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
        spacing: card.gap * 0.75

        Item {
            width: parent.width
            height: Math.max(appName.implicitHeight, timeLabel.implicitHeight, btnRow.height)

            Text {
                id: appName
                anchors.left: parent.left
                anchors.right: timeLabel.left
                anchors.rightMargin: Theme.paddingSm * card.us
                anchors.verticalCenter: parent.verticalCenter
                text: card.lab(card.n().appName || "")
                color: card.accent
                font.family: card.family
                font.pixelSize: Theme.fontSm * card.us
                font.weight: Math.min(900, card.st.fontWeight + 100)
                font.letterSpacing: card.st.letterSpacing * card.us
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
                font.family: card.family
                font.pixelSize: Theme.fontSm * card.us
                font.weight: card.st.fontWeight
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
            font.family: card.family
            font.pixelSize: Theme.fontMd * card.us
            font.weight: Math.min(900, card.st.fontWeight + 200)
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }

        Text {
            width: parent.width
            visible: (card.n().body || "").length > 0
            text: card.n().body || ""
            color: Theme.onSurfaceVariant
            font.family: card.family
            font.pixelSize: Theme.fontSm * card.us
            font.weight: card.st.fontWeight
            lineHeight: 1.1
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            maximumLineCount: card.showFull ? 9999 : card.compactLines
            elide: card.showFull ? Text.ElideNone : Text.ElideRight
        }

        Row {
            id: actionRow
            width: parent.width
            topPadding: Theme.paddingSm * card.us / 2
            spacing: card.gap * 0.5
            visible: card.visibleActions.length > 0 && card.showFull
            opacity: card.showFull ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: card.ms(Motion.rowFade); easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }

            Repeater {
                model: card.visibleActions

                delegate: Rectangle {
                    id: actionBtn
                    required property var modelData
                    required property int index

                    readonly property int count: card.visibleActions.length
                    width: (actionRow.width - actionRow.spacing * (count - 1)) / Math.max(1, count)
                    height: actionLabel.implicitHeight + Theme.paddingSm * 2 * card.us
                    radius: Math.min(height / 2, card.smallRadius)
                    border.width: card.borderW
                    border.color: actionHov.hovered ? card.accent : card.lineColor
                    color: actionHov.hovered ? card.accent
                        : index === 0 ? Theme.secondaryContainer
                        : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.08)

                    Behavior on color { ColorAnimation { duration: card.ms(Motion.rowFade); easing.type: Motion.easeType; easing.bezierCurve: Motion.easeCurve } }

                    Text {
                        id: actionLabel
                        anchors.centerIn: parent
                        width: parent.width - Theme.paddingMd * 2 * card.us
                        horizontalAlignment: Text.AlignHCenter
                        text: card.lab(actionBtn.modelData.text)
                        color: actionHov.hovered ? (card.critical ? Theme.onError : Theme.onPrimary)
                            : actionBtn.index === 0 ? Theme.onSecondaryContainer : Theme.onSurface
                        font.family: card.family
                        font.pixelSize: Theme.fontSm * card.us
                        font.weight: Math.min(900, card.st.fontWeight + 100)
                        font.letterSpacing: card.st.letterSpacing * card.us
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

    // Countdown, by the style's indicator. "bar": a straight rule on the bottom
    // edge that drains left to right, as thick as the style's border plus 2
    // when it casts a shadow. Any other value: the accent traces the rounded
    // border and recedes clockwise from the top.
    readonly property bool barIndicator: card.st.indicator === "bar"
    readonly property real indicatorW: Math.max(1, card.st.borderWidth + (card.st.shadowLevel > 0 ? 2 : 1)) * card.us

    Rectangle {
        id: timerBar
        visible: card.countingDown && card.barIndicator
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        height: card.indicatorW
        width: card.width * Math.max(0, Math.min(1, card.remaining))
        color: card.accent
    }

    Canvas {
        id: timerFrame
        anchors.fill: parent
        visible: card.countingDown && !card.barIndicator
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (!card.countingDown || card.barIndicator)
                return;
            const sw = card.indicatorW;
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
