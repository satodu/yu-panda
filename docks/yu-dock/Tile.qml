import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import shell.services
import "lib/shapes.js" as Shapes

// One app: its icon, the hover effect of the style, the active-app indicator
// and one mark per open window (up to four; a long fourth mark means more).
Item {
    id: tile

    required property var look
    required property string edge
    required property string appId
    property bool pinned: false
    property int distance: 99   // slots from the hovered tile, 0 = hovered
    property bool magnify: true
    signal menuAsked(real globalX, real globalY, int windows, bool isPinned)

    readonly property bool horizontal: tile.look.horizontal
    readonly property bool hovered: hover.hovered
    readonly property int windows: Dock.countFor(tile.appId)
    readonly property bool active: Dock.activeClass === tile.appId

    width: tile.horizontal ? tile.look.slot : tile.look.depth
    height: tile.horizontal ? tile.look.depth : tile.look.slot

    // Hover progress and ink drop, animated at the style's pace.
    property real glide: tile.hovered ? 1 : 0
    Behavior on glide {
        NumberAnimation { duration: tile.look.hoverMs; easing.type: tile.look.appearCurve }
    }
    property real bloom: tile.active ? 1 : 0
    Behavior on bloom {
        NumberAnimation { duration: tile.look.bloomMs; easing.type: tile.look.appearCurve }
    }
    // The facet light bar crosses the tile once when the pointer arrives.
    property real sweep: 1
    NumberAnimation {
        id: sweepRun
        target: tile
        property: "sweep"
        from: 0
        to: 1
        duration: tile.look.sweepMs
        easing.type: Easing.InOutCubic
    }
    onHoveredChanged: {
        if (tile.hovered && tile.look.facet && tile.look.sweepMs > 0)
            sweepRun.restart();
    }

    // The point `fromEdge` px in from the screen edge, `along` px along the tile.
    function pointX(along, fromEdge) {
        return tile.horizontal ? along : tile.edge === "left" ? fromEdge : tile.width - fromEdge;
    }
    function pointY(along, fromEdge) {
        return !tile.horizontal ? along : tile.edge === "top" ? fromEdge : tile.height - fromEdge;
    }

    // ── the icon's box ──────────────────────────────────────────────────
    Item {
        id: box
        width: tile.look.iconSize
        height: width
        x: tile.horizontal ? Math.round((tile.width - width) / 2)
            : tile.edge === "left" ? tile.look.band : tile.look.pad
        y: !tile.horizontal ? Math.round((tile.height - height) / 2)
            : tile.edge === "top" ? tile.look.band : tile.look.pad

        // ink drop of the active app: spreads from a small spot, slowly
        Shape {
            visible: tile.look.ink && tile.bloom > 0
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: tile.bloom
            ShapePath {
                fillColor: tile.look.alpha(tile.look.accent, 0.26)
                strokeColor: "transparent"
                PathSvg {
                    path: tile.look.ink && tile.bloom > 0 ? Shapes.blob(box.width / 2, box.height / 2,
                        box.width * 0.58 * (0.25 + 0.75 * tile.bloom), box.height * 0.55 * (0.25 + 0.75 * tile.bloom),
                        Shapes.seedFrom(tile.appId), 0.74, 0.36) : "M 0 0"
                }
            }
        }

        // hover, ink style: a pale wash gathers behind the icon
        Shape {
            visible: tile.look.settle && tile.glide > 0
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: tile.glide
            ShapePath {
                fillColor: tile.look.alpha(tile.look.secondary, 0.28)
                strokeColor: "transparent"
                PathSvg {
                    path: tile.look.settle && tile.glide > 0 ? Shapes.blob(box.width * 0.52, box.height * 0.5,
                        box.width * 0.52 * (0.7 + 0.3 * tile.glide), box.height * 0.5 * (0.7 + 0.3 * tile.glide),
                        Shapes.seedFrom(tile.appId) + 17, 0.76, 0.32) : "M 0 0"
                }
            }
        }

        // hover, cut style: a flat block rises from the edge side
        Rectangle {
            visible: tile.look.cut && tile.glide > 0
            readonly property real grown: Math.round(box.width * tile.glide)
            width: tile.horizontal ? box.width : grown
            height: tile.horizontal ? grown : box.height
            x: tile.edge === "right" ? box.width - width : 0
            y: tile.edge === "bottom" ? box.height - height : 0
            radius: Math.min(tile.look.radiusSmall, grown / 2)
            color: tile.look.alpha(tile.look.accent, 0.18)
        }

        // hover, facet style: a chamfered facet, then the light bar
        Shape {
            visible: tile.look.facet && tile.glide > 0
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: tile.look.alpha(tile.look.accent, 0.14 * tile.glide)
                strokeColor: "transparent"
                PathSvg { path: Shapes.path(Shapes.chamfer(box.width, box.height, tile.look.px(8), true)) }
            }
            ShapePath {
                fillColor: tile.look.alpha(tile.look.accent, tile.sweep > 0 && tile.sweep < 1 ? 0.30 : 0)
                strokeColor: "transparent"
                PathSvg {
                    path: {
                        if (!tile.look.facet || tile.sweep <= 0 || tile.sweep >= 1)
                            return "M 0 0";
                        const bandW = tile.look.px(16);
                        const head = tile.sweep * (box.width + box.height + bandW);
                        return Shapes.path(Shapes.band(Shapes.chamfer(box.width, box.height, tile.look.px(8), true),
                            true, box.width, box.height, head - bandW, head));
                    }
                }
            }
        }

        IconImage {
            anchors.fill: parent
            anchors.margins: tile.look.px(4)
            source: Dock.iconFor(tile.appId) || Icons.path("application-x-executable")
            // grows away from the screen edge
            transformOrigin: tile.edge === "bottom" ? Item.Bottom : tile.edge === "top" ? Item.Top
                : tile.edge === "left" ? Item.Left : Item.Right
            scale: !tile.magnify ? 1 : tile.distance === 0 ? 1 + tile.look.magnifyBy
                : tile.distance === 1 ? 1 + tile.look.magnifyNear : 1
            Behavior on scale {
                NumberAnimation { duration: tile.look.slideMs; easing.type: tile.look.appearCurve }
            }
        }
    }

    // ── active indicator: a bar flush on the screen edge ────────────────
    Shape {
        visible: !tile.look.ink && tile.bloom > 0
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: tile.look.accent
            strokeColor: "transparent"
            PathSvg {
                path: {
                    if (tile.look.ink || tile.bloom <= 0)
                        return "M 0 0";
                    const thick = Math.max(2, tile.look.px(tile.look.shadowLevel > 0 ? 3 : 2));
                    const along = tile.horizontal ? tile.width : tile.height;
                    const len = tile.look.iconSize * 0.76 * tile.bloom;
                    const a = (along - len) / 2, b = a + len;
                    // a chamfered style slants the bar's ends at 45 degrees
                    const s = tile.look.chamfered ? thick : 0;
                    return Shapes.path([
                        [tile.pointX(a, 0), tile.pointY(a, 0)],
                        [tile.pointX(b + s, 0), tile.pointY(b + s, 0)],
                        [tile.pointX(b, thick), tile.pointY(b, thick)],
                        [tile.pointX(a - s, thick), tile.pointY(a - s, thick)]
                    ]);
                }
            }
        }
    }

    // ── one mark per window ─────────────────────────────────────────────
    Repeater {
        model: Math.min(4, tile.windows)
        delegate: Shape {
            id: mark
            required property int index
            readonly property int shown: Math.min(4, tile.windows)
            readonly property bool overflow: tile.windows > 4 && index === 3
            readonly property real size: Math.max(3, tile.look.px(4))
            readonly property real space: Math.max(2, tile.look.px(3))
            readonly property real len: overflow ? size * 2.5 : size
            // the whole row, centred along the tile
            readonly property real total: shown * size + (shown - 1) * space
                + (tile.windows > 4 ? size * 1.5 : 0)
            readonly property real start: ((tile.horizontal ? tile.width : tile.height) - total) / 2
                + index * (size + space)
            // distance of the mark's centre from the screen edge
            readonly property real inward: Math.max(size / 2 + 1, tile.look.px(tile.look.ink ? 6 : 7))

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: tile.active ? tile.look.accent : tile.look.alpha(tile.look.text, 0.62)
                strokeColor: "transparent"
                PathSvg {
                    path: {
                        const a = mark.start, b = a + mark.len, h = mark.size / 2, c = mark.inward;
                        if (tile.look.ink) {
                            const mid = (a + b) / 2;
                            const r = h * (tile.active ? 1.35 : 1.15);
                            return Shapes.blob(tile.pointX(mid, c), tile.pointY(mid, c),
                                tile.horizontal ? mark.len / 2 * 1.2 : r, tile.horizontal ? r : mark.len / 2 * 1.2,
                                Shapes.seedFrom(tile.appId) + mark.index * 7, 0.74, 0.42);
                        }
                        const s = tile.look.chamfered ? h : 0;
                        return Shapes.path([
                            [tile.pointX(a - s, c - h), tile.pointY(a - s, c - h)],
                            [tile.pointX(b - s, c - h), tile.pointY(b - s, c - h)],
                            [tile.pointX(b + s, c + h), tile.pointY(b + s, c + h)],
                            [tile.pointX(a + s, c + h), tile.pointY(a + s, c + h)]
                        ]);
                    }
                }
            }
        }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onTapped: (point, button) => {
            if (button === Qt.RightButton) {
                const at = tile.mapToGlobal(tile.width / 2, tile.height / 2);
                tile.menuAsked(at.x, at.y, tile.windows, tile.pinned);
            } else if (button === Qt.MiddleButton) {
                const entry = DesktopEntries.heuristicLookup(tile.appId);
                if (entry)
                    AppLaunch.run(entry, null);
            } else {
                Dock.activate(tile.appId);
            }
        }
    }
}
