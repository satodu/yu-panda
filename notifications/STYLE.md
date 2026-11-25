# Custom notification style (Ryoku)

> **For the AI:** this file describes a redesign of the Ryoku shell's notification
> card that the user wants to keep. If asked to "reapply" it, follow
> **How to reapply** below.

## Context

- System: Ryoku (Arch + Hyprland + Quickshell). The Hub has no page for the look of
  notifications, and a plugin can't do it (plugins can't replace shell parts, and
  the shell is the only notification server on D-Bus).
- The customization is a **fork** of the shipped card in the overlay
  `~/.config/ryoku/user_edits/`, which survives updates.
- **Never** edit `/usr/share/ryoku/` or `~/.config/quickshell/` directly (they are
  overwritten on every `ryoku update` / `ryoku materialize`).

## Files involved

| File | What it is |
|---|---|
| `~/.config/ryoku/user_edits/quickshell/shell/modules/notifications/NotificationCard.qml` | the restyled card (fork of the shipped one) |
| `~/.config/ryoku/user_edits/quickshell/shell/modules/notifications/WindowRounding.js` | window-rounding cache (user-only file, Ryoku doesn't ship it) |
| `~/.config/ryoku/user_edits/quickshell/shell/services/Notifs.qml` | notification service overlay (adds timer pause/resume on hover) |
| `~/.config/hypr/user.lua` | must **not** contain a blur layer rule for `ryoku-notifications` (removed on 2026-10-15) |
| `/usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml` | Ryoku's **original** card (read-only, baseline for diffing) |

The same card is used by the popups (`NotificationPopups.qml`, layer namespace
`ryoku-notifications`) and by the history panel (`MenuNotifications.qml`).

## The style (spec)

Every colour comes from the `Theme` singleton (`import shell.services`), which
follows **matugen** while the theme is "Wallpaper". No hardcoded colours.

- **Background:** **one solid colour**, `Theme.surface` (alpha 1.0): the
  darkest surface role, the same one the rest of the shell (bar, popouts,
  panels) uses. **No accent gradient/wash** on top: the user wants a single flat
  colour. The image avatar's app badge ring also uses `Theme.surface`.
- **No blur:** the user found the frosted blur didn't match the rest of the
  system. There is no layer rule for `^ryoku-notifications$` in `user.lua`; do
  not add one back, and keep the card opaque (a translucent card without blur
  shows the windows behind it unblurred).
- **Spacing (roomier):** inner padding `pad` = **14px** × `us` (was
  `Theme.paddingMd` = 8); vertical spacing between header / summary / body /
  actions = **6px** × `us` (was `Theme.paddingSm` = 4). The avatar margin and the
  card height follow `pad`.
- **Corners:** follow Ryoku's window rounding = Hyprland `decoration:rounding`
  (set in the Hub, written to `hypr/settings.lua`), read with
  `hyprctl getoption decoration:rounding -j` and cached in `WindowRounding.js`
  (refreshed every 5 s). Defaults to 16 until the first read.
- **Border:** none (`border.width: 0`, removed 2026-11-25). The countdown outline
  below is kept.
- **Accent:** `Theme.primary`; `Theme.error` for **critical** urgency.
- **Left avatar (42px):**
  - if the notification has an `image` → rounded-cropped image (MultiEffect mask)
    plus a round app-icon badge at the bottom-right corner;
  - else the app icon (via `Icons.path`, trying `appIcon`, `desktopEntry`,
    lower-cased `appName`) on a tile in the accent colour at alpha 0.18;
  - else the Material icon `notifications` (`priority_high` when critical).
  - avatar radius = `min(size/2, rounding * 0.75)`.
- **Header:** app name in the accent colour (DemiBold, letter-spacing 0.3), time in
  `onSurfaceVariant` at 0.8 opacity, round buttons (open / expand / close); the
  close hover uses `Theme.error`.
- **Summary:** `onSurface`, bold, `Theme.fontMd`. **Body:** `onSurfaceVariant`,
  clamped to 2 lines in the compact popup, expands with the chevron.
- **Actions:** side-by-side pills of equal width; the first in
  `secondaryContainer`/`onSecondaryContainer`, the rest `onSurface` at alpha 0.08;
  hover → accent with `onPrimary` (or `onError`).
- **Countdown outline:** 2px stroke in the accent colour (alpha 0.9) tracing the
  rounded border and draining over the popup lifespan (the original used a
  hardcoded orange, `Theme.flameGlow`).
- **Pause on hover:** hovering the cursor over the notification card pauses both
  the visual countdown outline and the popup dismissal timer in `Notifs`; when
  the cursor leaves, both smoothly resume.
- **Behaviour/API identical to the original:** properties `notif`, `compact`,
  `expanded`, `unifiedFrame`, `us`, `lifespanMs`, signal `actionInvoked()`,
  function `n()`; with `unifiedFrame: true` the card has no background, border or
  countdown.

## How to reapply

1. **Diff against the current original** (Ryoku may have changed the card):
   `diff /usr/share/ryoku/config/quickshell/shell/modules/notifications/NotificationCard.qml <fork>`.
   If the original gained new properties, signals, imports or behaviour, port them
   into the fork while keeping the style above. If it moved or was renamed, find it
   (`rg -l "NotificationCard" ~/.config/quickshell/shell`).
2. **Recreate the files** if missing, using the reference code below (adjusted per
   step 1): `NotificationCard.qml` and `WindowRounding.js` at the overlay path.
3. **Make sure there is no blur:** `rg -n "ryoku-notifications" ~/.config/hypr/user.lua`
   must find nothing. If a blur rule is there, remove it and run
   `hyprctl reload` + `hyprctl configerrors`.
4. **Apply:** `ryoku materialize`, then `ryoku-shell reload`. The reload may
   crash Quickshell once or more (OpenSSL / `QCryptographicHash` while compiling
   QML, "Not restarting to avoid a crash loop"); the daemon brings it back in
   a few seconds. Confirm with `hyprctl layers` (`ryoku-widgets` present).
5. **Test** (popups don't show while Do Not Disturb is on: check
   `"dnd"` in `~/.local/state/ryoku/flags.json`; the toasts still land in the
   history panel): `notify-send -a Test -i firefox "Title" "Long body..."` and
   `notify-send -a Discord -u critical "Urgent" "Test"` (avoid `-A`: it blocks the
   terminal waiting for a click). Check errors with
   `journalctl --user -u ryoku-shell --since "-1min" | rg -i notif`.
6. **Undo everything:** `ryoku reset quickshell/shell/modules/notifications/NotificationCard.qml`,
   and delete `WindowRounding.js` from the overlay.

## Changelog

- **2026-09-29:** first version (translucent 0.80 card + Hyprland blur rule).
- **2026-10-15:** blur removed (rule deleted from `user.lua`), background made
  solid, padding 8 → 14px and inner spacing 4 → 6px. Then the background went
  from `surfaceContainerLow` to the darker `Theme.surface` and the accent
  gradient was removed (single flat colour, matches the rest of the system).
  The code below is this version.
- **2026-11-25:** card border removed (`border.width: 0`); countdown outline kept.
  In the reference code below, replace the two `border.*` lines of the card
  (`border.width` / `border.color`) with `border.width: 0`.

## Reference code (version of 2026-10-15, Hyprland 0.56.2)

### `WindowRounding.js`

```javascript
.pragma library

// Hyprland decoration:rounding, shared by every NotificationCard so opening the
// history panel does not spawn one hyprctl per card. Stale after maxAgeMs so a
// rounding change made in the Hub reaches the next toast.
var value = -1;
var fetchedAt = 0;
var maxAgeMs = 5000;

function fresh() {
    return value >= 0 && (Date.now() - fetchedAt) < maxAgeMs;
}

function store(v) {
    value = v;
    fetchedAt = Date.now();
}
```

### `NotificationCard.qml`

```qml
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
    border.width: card.unifiedFrame ? 0 : Math.max(1, card.us)
    border.color: Qt.rgba(card.accent.r, card.accent.g, card.accent.b, card.critical ? 0.7 : 0.25)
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
```

### `Notifs.qml` — pause/resume on hover additions

In `~/.config/ryoku/user_edits/quickshell/shell/services/Notifs.qml`:

```qml
    // Remaining time (ms) captured when hovering over a popup to pause it.
    property var popupPausedRemaining: ({})

    function pausePopup(n) {
        if (!n) return;
        var id = n.id;
        var due = root.popupExpireAt[id];
        if (due !== undefined) {
            var rem = Math.max(0, due - Date.now());
            var p = Object.assign({}, root.popupPausedRemaining);
            p[id] = rem;
            root.popupPausedRemaining = p;

            var e = Object.assign({}, root.popupExpireAt);
            delete e[id];
            root.popupExpireAt = e;
            schedulePopupReap();
        }
    }

    function resumePopup(n) {
        if (!n) return;
        var id = n.id;
        var rem = root.popupPausedRemaining[id];
        if (rem !== undefined) {
            var p = Object.assign({}, root.popupPausedRemaining);
            delete p[id];
            root.popupPausedRemaining = p;

            var e = Object.assign({}, root.popupExpireAt);
            e[id] = Date.now() + rem;
            root.popupExpireAt = e;
            schedulePopupReap();
        }
    }
```

