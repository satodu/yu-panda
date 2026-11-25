pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services
import Ryoku.Ui.Singletons
import "../../services/lib/screens.js" as Screens
import "../../styles"

// Notification popup surface (contract 07 sec 1/2.4, sec 8; contract 12 sec 1).
// A per-monitor overlay layer surface anchored to the top edge, on the left or
// right (or centred) per the position setting, reserving nothing (exclusive
// zone 0) and never taking keyboard focus. It holds the flat, newest-first popup
// list (newest at index 0) at a fixed 400 px content width with 14 px between
// cards, floating 16 px off the corner. Each card arrives from off the edge it
// is anchored to (slide + fade + a small scale settle, Motion.notifIn) and, on
// close, is flicked back out the same way (slide + shrink + fade, Motion.notifOut)
// while the cards below hold their slot until it clears, then rise. The surface
// holds its height for a card that is still leaving and unmaps Motion.notifHide
// after the list empties, so the last exit is neither clipped nor cut short; a
// popup arriving in that wait cancels the unmap.
//
// `Notifs.popups` is reassigned as a whole array on every change, which resets a
// plain view (no per-item add/remove animation). A local `cards` ListModel is
// reconciled against it incrementally so the ListView's add/remove/displaced
// transitions actually fire per card.
PanelWindow {
    id: win

    required property var modelData
    // Per-monitor UI scale (shell.json displays.ui_scale): multiplies this
    // surface's own logical sizes so one monitor's toasts shrink/grow without
    // touching the compositor scale. Default 1.0 is a byte-identical no-op.
    readonly property real us: Tokens.uiScaleFor(modelData ? modelData.name : "")
    // Base logical px: content width 400, inter-card spacing 14, corner float 16.
    // These are multiplied by `us` above (1.0 = the base), the only scale term;
    // the column does not otherwise grow with monitor or accessibility font scale.

    // Popup anchoring (contract 07 sec 7): Left -> top+left, Right (default) ->
    // top+right, Center -> top only (horizontally centred). The live setting is
    // notifications.notification_position (contract 14, owned by the settings
    // slice); it defaults to Right, the reference default, until that key lands.
    property string position: "Right"
    // popup_window_margins (contract 07 sec 8), default 0.
    property real margin: 0

    // Base breathing room off the screen corner, on top of the configurable
    // popup margin, so the toast column floats instead of sitting flush.
    readonly property real inset: 16 * win.us

    // Room around the cards inside the layer surface so a hard shadow (4 px
    // offset) and an accent glow (up to ~10 px) are not clipped by the window.
    // The window grows by this on every side and the margins shrink by the
    // same amount, so the cards stay exactly where they were. Never above
    // `inset`, so the margin cannot go negative.
    readonly property real bleed: Math.min(12 * win.us, win.inset)

    // How far off its own edge a card starts and leaves. Centred popups have no
    // edge to come from, so they only fade.
    readonly property real slideFrom: position === "Left" ? -implicitWidth
        : position === "Center" ? 0 : implicitWidth

    // "settle" styles leave by fading in place; the others are flicked away.
    readonly property bool settleExit: !!YuStyle.current && YuStyle.current.motionKind === "settle"

    readonly property var popups: Notifs.popups
    property bool mapped: false

    // Toasts only on the primary output (first deduped screen, same rule as the bar).
    readonly property bool isPrimary: {
        var list = Screens.uniqueByName(Quickshell.screens)
        return list.length > 0 && !!modelData && list[0].name === modelData.name
    }

    screen: modelData
    visible: mapped && isPrimary && Config.barStyle !== "nacre"
    color: "transparent"
    // Exclusive zone 0: reserve nothing, respect other layers' zones (contract
    // 12 sec 1). ExclusionMode.Ignore would request -1 instead.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "ryoku-notifications"

    anchors.top: true
    anchors.left: position === "Left"
    anchors.right: position === "Right"
    margins.top: inset + margin - bleed
    margins.left: inset + margin - bleed
    margins.right: inset + margin - bleed

    implicitWidth: 400 * win.us + 2 * bleed
    // The surface is as tall as its cards, but never shorter than a card that is
    // still leaving: the window clips, so collapsing to 1 px under the last toast
    // wiped its exit slide instead of letting it glide off the edge.
    implicitHeight: Math.max(1, list.contentHeight, exitFloor) + 2 * bleed
    // Height held for a leaving card, released once its exit has finished. This
    // must outlast the whole dismiss: the flicked card slides out over notifOut,
    // then the cards below wait that long and rise over durFastSpatial. Releasing
    // sooner would drop the surface under a card still rising and clip its foot.
    property real exitFloor: 0
    Timer {
        id: exitHold
        interval: Motion.notifOut + Tokens.durFastSpatial + 60
        onTriggered: win.exitFloor = 0
    }
    // Only follow the height once cards are already up: growing from nothing
    // wiped the first toast open top-down, which read as the card unrolling
    // rather than arriving. With cards present the ease still keeps a leaving
    // one from being clipped by the surface shrinking under it.
    Behavior on implicitHeight {
        enabled: cards.count > 1
        NumberAnimation { duration: Motion.rowReveal; easing.type: Motion.rowRevealCurve }
    }

    // Newest-first card view, reconciled from Notifs.popups by id.
    ListModel { id: cards }

    function indexOfId(id) {
        for (var i = 0; i < cards.count; i++)
            if (cards.get(i).nid === id)
                return i;
        return -1;
    }
    function sync() {
        var incoming = win.popups;
        // Drop cards whose notification is gone (this triggers the remove slide).
        for (var i = cards.count - 1; i >= 0; i--) {
            var id = cards.get(i).nid;
            var keep = false;
            for (var k = 0; k < incoming.length; k++)
                if (incoming[k].id === id) { keep = true; break; }
            if (!keep) {
                // Pin the surface at its current height for the exit's duration,
                // then let it settle; otherwise the last card leaves a 1 px
                // window that clips the slide it is in the middle of.
                win.exitFloor = Math.max(win.exitFloor, list.contentHeight);
                exitHold.restart();
                cards.remove(i);
            }
        }
        // Insert new cards and reorder to match the newest-first incoming order.
        for (var j = 0; j < incoming.length; j++) {
            var p = incoming[j];
            var cur = win.indexOfId(p.id);
            if (cur < 0)
                cards.insert(j, { nid: p.id, entry: p });
            else if (cur !== j)
                cards.move(cur, j, 1);
        }
    }

    // Map immediately on the first popup; unmap 260 ms after the list empties,
    // re-checking emptiness so a popup arriving during the wait cancels it.
    // Map before the first card lands. A ListView does not animate its initial
    // population, so syncing in the same frame the surface maps skipped the
    // arrival entirely and left the window resize as the only motion.
    onPopupsChanged: {
        if (popups.length > 0) {
            unmapTimer.stop();
            if (!mapped) {
                mapped = true;
                Qt.callLater(win.sync);
                return;
            }
        } else {
            unmapTimer.restart();
        }
        sync();
    }
    Component.onCompleted: {
        sync();
        mapped = popups.length > 0;
    }

    Timer {
        id: unmapTimer
        interval: Motion.notifHide
        onTriggered: if (win.popups.length === 0) win.mapped = false
    }

    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: win.bleed
        anchors.rightMargin: win.bleed
        anchors.topMargin: win.bleed
        height: contentHeight
        spacing: 14 * win.us
        interactive: false
        model: cards

        // Physical dismiss and arrival (contract 12 sec 5, eye-candy pass): a
        // toast is flicked off the edge it lives on rather than fading in place,
        // and the stack settles up behind it instead of teleporting.
        //
        // add: the card arrives from off its own edge on the emphasized settle,
        // with a small scale settle so it reads as landing, not just sliding.
        // remove: the card slides out toward its edge on the overshoot spatial
        // curve while it shrinks and fades on the effects curve, all in
        // parallel, so it reads as flicked away instead of dissolving.
        // removeDisplaced: the cards below hold their slot until the flicked card
        // has cleared (a PauseAnimation the length of the exit), then rise on the
        // spatial curve, so the gap never collapses before the dismiss reads. It
        // also restores x/opacity/scale for a card caught mid-arrival, so an
        // interrupted card never sticks half-flicked. displaced does the same for
        // an arrival-time reorder.
        // The card plays its own entrance from the active style's motionKind
        // (cut, settle, bloom; see NotificationCard.qml), so the list adds
        // nothing here: animating opacity/x/scale as well would fight it.
        add: Transition {}
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
            NumberAnimation { properties: "opacity"; to: 1; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
            NumberAnimation { property: "x"; to: 0; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
            NumberAnimation { property: "scale"; to: 1; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
        }
        // Exit by style: "settle" only fades (no slide, no shrink); the others
        // are flicked off the edge they live on.
        remove: Transition {
            NumberAnimation { property: "x"; to: win.settleExit ? 0 : win.slideFrom; duration: Motion.notifOut; easing.type: Motion.easeType; easing.bezierCurve: Tokens.curveDefaultSpatial }
            NumberAnimation { property: "scale"; to: win.settleExit ? 1 : 0.8; duration: Motion.notifOut; easing.type: Motion.easeType; easing.bezierCurve: Tokens.curveDefaultEffects }
            NumberAnimation { properties: "opacity"; to: 0; duration: Motion.notifOut; easing.type: Motion.easeType; easing.bezierCurve: Tokens.curveDefaultEffects }
        }
        removeDisplaced: Transition {
            SequentialAnimation {
                PauseAnimation { duration: Motion.notifOut }
                NumberAnimation { properties: "y"; duration: Tokens.durFastSpatial; easing.type: Motion.easeType; easing.bezierCurve: Tokens.curveDefaultSpatial }
            }
            NumberAnimation { properties: "opacity"; to: 1; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
            NumberAnimation { property: "x"; to: 0; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
            NumberAnimation { property: "scale"; to: 1; duration: Motion.notifIn; easing.type: Motion.easeType; easing.bezierCurve: Motion.notifInCurve }
        }

        delegate: NotificationCard {
            required property var entry
            width: ListView.view ? ListView.view.width : implicitWidth
            notif: entry
            us: win.us
            // Popups are compact and expand on demand; the grow/collapse scales
            // about the anchored corner (top-right, top-left or top-centre).
            compact: true
            transformOrigin: win.position === "Left" ? Item.TopLeft
                : win.position === "Center" ? Item.Top : Item.TopRight
            // The popup drains its countdown frame over its own display lifespan;
            // a persistent popup (ttl -1) passes 0 and draws no frame.
            lifespanMs: { const t = Notifs.popupTtl(entry); return t < 0 ? 0 : t; }
            // The popup has no menu to close, so it ignores actionInvoked.
        }
    }
}
