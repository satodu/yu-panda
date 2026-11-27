import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import shell.services
import shell.modules.stage.frame
import stage
// Not in the repo folder: dev/dock-local.sh copies the repo's styles/ here when
// it packs the dock, so the styles keep one source.
import "styles"

// Yu Dock: one plank on a screen edge, flush with it or floating off it, that
// wears the active yu-panda style (Oriental Brutalismo, Galdr or Shizuka) and
// changes with it, live.
Item {
    id: root

    // ── the dock host's contract ────────────────────────────────────────
    required property var screen
    property bool surfaceVisible: true
    property bool stageEditing: false

    // ── the settings every dock shares (Edit desktop -> Dock) ───────────
    readonly property string edge: Dock.resolvedEdge()
    readonly property bool horizontal: root.edge === "top" || root.edge === "bottom"
    readonly property real wantedSize: Number(Dock.cfg("size", 44))
    readonly property bool autohide: Dock.cfg("autohide", true)
    readonly property bool magnify: Dock.cfg("magnify", true)
    readonly property var pins: Dock.pinnedOrStarter()
    // Pinned apps, then running ones. The list changes only when its content
    // does, so tiles survive focus changes.
    readonly property string appKey: Dock.resolve(root.pins).join("\n")
    readonly property var apps: root.appKey === "" ? [] : root.appKey.split("\n")

    readonly property string screenName: root.screen ? root.screen.name : ""
    readonly property real screenWidth: root.screen?.width ?? 1920
    readonly property real screenHeight: root.screen?.height ?? 1080

    // ── the dock's own setting (~/.config/yu-panda/dock.json) ───────────
    Prefs { id: prefs }

    Look {
        id: skinLook
        style: YuStyle.current
        edge: root.edge
        floating: prefs.floating
        hasMedia: prefs.media && Media.present
        wantedSize: root.wantedSize
        // leave the ends of the edge free, more of it on a side edge for bars
        room: root.horizontal ? root.screenWidth * 0.96 : root.screenHeight * 0.88
        appCount: root.apps.length
    }

    // The plank's thickness, its gap from the edge, and the two together.
    readonly property real depth: skinLook.depth
    readonly property real edgeGap: skinLook.edgeGap
    readonly property real extent: skinLook.extent
    // Click-through room beyond the plank for magnified icons and the name tag.
    readonly property real headroom: root.horizontal
        ? Math.round(skinLook.iconSize * 0.3) + skinLook.px(56) : 220
    // What a hidden plank leaves on the edge, and how far in the edge strip
    // listens. It spans a floating plank's gap, so the pointer can cross it.
    readonly property real sliver: 3
    readonly property real reach: Math.max(6, root.edgeGap)

    readonly property bool fullscreen: Wm.outputHasFullscreen(root.screenName)
    readonly property bool menuHere: Dock.menuOpen && Dock.menuScreen === root.screenName
    readonly property bool revealed: {
        if (root.stageEditing)
            return true;
        // Stand aside for a full-screen window unless the pointer is on the dock.
        if (root.fullscreen)
            return plank.hovered;
        return !root.autohide || !Dock.anyFocused || plank.hovered || peekHover.hovered || root.menuHere;
    }
    // Out of sight altogether, not just tucked into its sliver.
    readonly property bool gone: root.fullscreen && !root.revealed

    onRevealedChanged: if (root.revealed && !root.stageEditing) plank.playReveal()
    readonly property string styleId: YuStyle.currentId
    onStyleIdChanged: Qt.callLater(plank.playReveal)

    width: 0
    height: 0

    // The edge this dock holds while the Stage Editor frames its monitor, so
    // the editor's desktop icons keep clear of it.
    function publishInset() {
        GlobalStates.setDockInset(root.screenName, root.stageEditing ? root.edge : "", root.extent);
    }
    onStageEditingChanged: root.publishInset()
    onEdgeChanged: root.publishInset()
    onExtentChanged: root.publishInset()
    Component.onCompleted: {
        root.publishInset();
        Qt.callLater(plank.playReveal);
    }
    Component.onDestruction: GlobalStates.setDockInset(root.screenName, "", 0)

    PanelWindow {
        id: window

        screen: root.screen
        visible: root.surfaceVisible
        color: "transparent"
        WlrLayershell.namespace: "ryoku-dock-yu"
        // Above the lifted desktop while the Stage Editor shows it.
        WlrLayershell.layer: root.stageEditing ? WlrLayer.Overlay : WlrLayer.Top
        exclusionMode: ExclusionMode.Normal
        // A dock that stays put keeps windows clear of it; one that hides floats.
        exclusiveZone: root.autohide ? 0 : root.extent
        anchors {
            left: root.horizontal || root.edge === "left"
            right: root.horizontal || root.edge === "right"
            top: !root.horizontal || root.edge === "top"
            bottom: !root.horizontal || root.edge === "bottom"
        }
        implicitHeight: root.horizontal ? frame.extent : 0
        implicitWidth: root.horizontal ? 0 : frame.extent

        // Only the plank and, when it hides automatically, the strip at the
        // edge take input; everything else stays click-through. The strip stays
        // while the plank slides in, so the pointer is never dropped midway.
        readonly property rect plankRect: root.gone ? Qt.rect(0, 0, 0, 0)
            : frame.maskRect(plank.x, plank.y, plank.width, plank.height)
        readonly property rect peekRect: root.gone || !root.autohide ? Qt.rect(0, 0, 0, 0)
            : frame.maskRect(peek.x, peek.y, peek.width, peek.height)
        mask: Region {
            Region {
                x: Math.round(window.plankRect.x)
                y: Math.round(window.plankRect.y)
                width: Math.round(window.plankRect.width)
                height: Math.round(window.plankRect.height)
            }
            Region {
                x: Math.round(window.peekRect.x)
                y: Math.round(window.peekRect.y)
                width: Math.round(window.peekRect.width)
                height: Math.round(window.peekRect.height)
            }
        }

        // Draws the dock with the desktop when the Stage Editor shrinks this
        // monitor into its card.
        StageFramedLayer {
            id: frame
            screenName: root.screenName
            edge: root.edge
            restThickness: root.extent + root.headroom
            screenWidth: root.screenWidth
            screenHeight: root.screenHeight
            originX: window.anchors.left ? 0 : screenWidth - window.width
            originY: window.anchors.top ? 0 : screenHeight - window.height

            Plank {
                id: plank

                look: skinLook
                edge: root.edge
                apps: root.apps
                pins: root.pins
                screenName: root.screenName
                magnify: root.magnify
                live: root.revealed && root.surfaceVisible && !root.stageEditing

                // At rest it is flush with the edge, or the gap off it. Hidden,
                // it slides off and leaves its sliver on the edge; for a
                // full-screen window it leaves nothing.
                readonly property real away: root.revealed ? 0
                    : root.gone ? root.extent + 2 : root.extent - root.sliver
                // Distance moved off the edge, animated on its own so a change
                // of edge or length never glides across the screen.
                property real offset: away
                Behavior on offset {
                    NumberAnimation { duration: skinLook.slideMs; easing.type: skinLook.appearCurve }
                }
                // distance of the plank from its edge, negative once off it
                readonly property real inset: root.edgeGap - offset
                x: root.horizontal ? Math.round((parent.width - width) / 2)
                    : root.edge === "left" ? inset : parent.width - width - inset
                y: !root.horizontal ? Math.round((parent.height - height) / 2)
                    : root.edge === "top" ? inset : parent.height - height - inset
            }

            NameTag {
                id: nameTag

                look: skinLook
                edge: root.edge
                name: root.revealed ? plank.hoverName : ""

                // clear of a magnified icon
                readonly property real off: skinLook.px(8)
                    + (root.magnify ? Math.max(0, Math.round(skinLook.iconSize * skinLook.magnifyBy) - skinLook.pad) : 0)
                function within(v, size, limit) { return Math.round(Math.max(4, Math.min(limit - size - 4, v))); }
                x: root.horizontal ? within(plank.x + plank.hoverAlong - width / 2, width, parent.width)
                    : root.edge === "left" ? plank.x + plank.width + off : plank.x - width - off
                y: !root.horizontal ? within(plank.y + plank.hoverAlong - height / 2, height, parent.height)
                    : root.edge === "top" ? plank.y + plank.height + off : plank.y - height - off
            }

            // The strip at the very edge that brings a hidden plank back.
            Item {
                id: peek
                x: root.horizontal ? plank.x : root.edge === "left" ? 0 : parent.width - root.reach
                y: !root.horizontal ? plank.y : root.edge === "top" ? 0 : parent.height - root.reach
                width: root.horizontal ? plank.width : root.reach
                height: root.horizontal ? root.reach : plank.height
                HoverHandler { id: peekHover }
            }
        }
    }
}
