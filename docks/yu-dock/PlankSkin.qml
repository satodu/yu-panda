import QtQuick
import QtQuick.Shapes
import "lib/shapes.js" as Shapes

// The plank's body and its static decoration, all driven by the style: hard
// shadow, straight or chamfered fill, then whatever the `decor` tokens name.
// No borders anywhere. Nothing here takes input.
Item {
    id: skin

    required property var look
    required property string edge
    // 0..1 progress of the facet wipe; 1 when the plank is fully drawn.
    property real reveal: 1
    property bool shadowShown: true
    property int seed: 0

    readonly property bool horizontal: skin.look.horizontal
    // Lengths along and across the plank.
    readonly property real span: skin.horizontal ? skin.width : skin.height
    readonly property real thick: skin.horizontal ? skin.height : skin.width
    // Facet reveal: marks at the lead end fade with the front, marks at the
    // tail end wait until the front gets there.
    readonly property real decorOpacity: skin.look.facet ? skin.reveal : 1
    readonly property real tailOpacity: skin.look.facet ? Math.max(0, skin.reveal * 4 - 3) : 1

    // Only the two corners away from the screen edge are rounded.
    readonly property real cornerTL: skin.edge === "bottom" || skin.edge === "right" ? skin.look.radius : 0
    readonly property real cornerTR: skin.edge === "bottom" || skin.edge === "left" ? skin.look.radius : 0
    readonly property real cornerBL: skin.edge === "top" || skin.edge === "right" ? skin.look.radius : 0
    readonly property real cornerBR: skin.edge === "top" || skin.edge === "left" ? skin.look.radius : 0

    // ── body ────────────────────────────────────────────────────────────
    Rectangle {
        visible: !skin.look.chamfered && skin.look.shadow > 0
        x: skin.look.shadowX
        y: skin.look.shadowY
        width: skin.width
        height: skin.height
        topLeftRadius: skin.cornerTL
        topRightRadius: skin.cornerTR
        bottomLeftRadius: skin.cornerBL
        bottomRightRadius: skin.cornerBR
        color: skin.look.shadowColor
        opacity: skin.shadowShown ? 1 : 0
    }

    Rectangle {
        visible: !skin.look.chamfered
        anchors.fill: parent
        topLeftRadius: skin.cornerTL
        topRightRadius: skin.cornerTR
        bottomLeftRadius: skin.cornerBL
        bottomRightRadius: skin.cornerBR
        color: skin.look.surface
    }

    Shape {
        visible: skin.look.chamfered
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: skin.width
                y2: skin.height
                GradientStop { position: 0.0; color: Qt.tint(skin.look.surface, skin.look.alpha(skin.look.accent, 0.10)) }
                GradientStop { position: 0.55; color: skin.look.surface }
                GradientStop { position: 1.0; color: Qt.tint(skin.look.surface, skin.look.alpha(skin.look.accent, 0.05)) }
            }
            PathSvg {
                path: {
                    if (!skin.look.chamfered)
                        return "M 0 0";
                    const all = Shapes.chamfer(skin.width, skin.height, skin.look.chamfer, skin.look.diagonal);
                    return Shapes.path(skin.reveal >= 1 ? all : Shapes.wiped(all, skin.horizontal,
                        skin.width, skin.height, skin.reveal * (skin.width + skin.height)));
                }
            }
        }
    }

    // ── ink: two washes, sumi spatter, ghost glyphs ─────────────────────
    Item {
        id: inkLayer
        visible: skin.look.has("ink")
        anchors.fill: parent

        // A patch placed by fractions along and across the plank.
        function patch(along, across, ra, rc, salt) {
            const a = skin.span * along, c = skin.thick * across;
            const rl = skin.span * ra, rt = skin.thick * rc;
            return skin.horizontal ? Shapes.blob(a, c, rl, rt, skin.seed + salt, 0.72, 0.34)
                : Shapes.blob(c, a, rt, rl, skin.seed + salt, 0.72, 0.34);
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: skin.look.alpha(skin.look.secondary, 0.15)
                strokeColor: "transparent"
                PathSvg { path: skin.look.has("ink") ? inkLayer.patch(0.73, 0.54, 0.17, 0.38, 11) : "M 0 0" }
            }
            ShapePath {
                fillColor: skin.look.alpha(skin.look.secondary, 0.11)
                strokeColor: "transparent"
                PathSvg { path: skin.look.has("ink") ? inkLayer.patch(0.27, 0.42, 0.16, 0.33, 23) : "M 0 0" }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: skin.look.alpha(skin.look.accent, 0.30)
                strokeColor: "transparent"
                PathSvg {
                    path: skin.look.has("ink") ? Shapes.speckles(skin.width, skin.height,
                        Math.round(skin.span / 48) + 3, skin.seed + 31, skin.look.px(9), skin.look.k) : "M 0 0"
                }
            }
            ShapePath {
                fillColor: skin.look.alpha(skin.look.secondary, 0.38)
                strokeColor: "transparent"
                PathSvg {
                    path: skin.look.has("ink") ? Shapes.speckles(skin.width, skin.height,
                        Math.round(skin.span / 30) + 5, skin.seed + 47, skin.look.px(9), skin.look.k) : "M 0 0"
                }
            }
        }

        // The first glyph large at the tail end, the second small at the lead.
        Text {
            visible: skin.look.glyphs.length > 0
            text: skin.look.glyphs.charAt(0)
            // held inside the plank's end
            x: skin.horizontal ? skin.width - width - skin.look.px(5) : (skin.width - width) / 2
            y: skin.horizontal ? (skin.height - height) / 2 : skin.height - height - skin.look.px(1)
            font.family: skin.look.cjkSerif
            font.pixelSize: Math.max(8, Math.round(skin.thick * 0.56))
            color: skin.look.alpha(skin.look.secondary, 0.20)
        }
        Text {
            visible: skin.look.glyphs.length > 1
            text: skin.look.glyphs.charAt(1)
            x: skin.horizontal ? skin.look.lead * 0.55 - width / 2 : (skin.width - width) / 2
            y: skin.horizontal ? (skin.height - height) / 2 : skin.look.lead * 0.55 - height / 2
            rotation: -6
            font.family: skin.look.cjkSerif
            font.pixelSize: Math.max(8, Math.round(skin.thick * 0.42))
            color: skin.look.alpha(skin.look.secondary, 0.26)
        }
    }

    // ── dot matrix: equal dots on a regular grid, in the lead end ───────
    Grid {
        id: matrix
        visible: skin.look.has("halftone")
        readonly property real step: Math.max(5, skin.look.px(8))
        readonly property real dot: Math.max(1.6, 2.4 * skin.look.k)
        // The lead end, less a margin.
        readonly property real areaW: skin.horizontal ? skin.look.lead - skin.look.px(8) : skin.width - skin.look.px(16)
        readonly property real areaH: skin.horizontal ? skin.height - skin.look.px(18) : skin.look.lead - skin.look.px(8)
        readonly property int across: Math.max(1, Math.floor(areaW / step))
        readonly property int down: Math.max(1, Math.floor(areaH / step))
        columns: across
        x: Math.round(((skin.horizontal ? skin.look.lead : skin.width) - across * step) / 2)
        y: Math.round(((skin.horizontal ? skin.height : skin.look.lead) - down * step) / 2)
        Repeater {
            model: skin.look.has("halftone") ? matrix.across * matrix.down : 0
            delegate: Item {
                width: matrix.step
                height: matrix.step
                Rectangle {
                    anchors.centerIn: parent
                    width: matrix.dot
                    height: width
                    radius: width / 2
                    color: skin.look.alpha(skin.look.secondary, 0.34)
                }
            }
        }
    }

    // ── hanko: the card's square seal, in the tail end ──────────────────
    Rectangle {
        id: hanko
        visible: skin.look.has("hanko") && skin.look.glyphs.length > 0
        readonly property real side: Math.round(Math.min(skin.look.px(28), skin.thick * 0.6))
        width: side
        height: side
        radius: Math.max(1, skin.look.px(2))
        x: Math.round(skin.horizontal ? skin.width - (skin.look.tail + side) / 2 : (skin.width - side) / 2)
        y: Math.round(skin.horizontal ? (skin.height - side) / 2 : skin.height - (skin.look.tail + side) / 2)
        rotation: -3
        color: skin.look.alpha(skin.look.accent, 0.12)
        // The seal's own rim (part of the stamp, as on the card).
        border.width: Math.max(1, Math.round(2 * skin.look.k))
        border.color: skin.look.alpha(skin.look.accent, 0.55)
        Grid {
            anchors.centerIn: parent
            columns: 2
            Repeater {
                model: 4
                delegate: Text {
                    required property int index
                    width: hanko.side * 0.4
                    height: width
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    // the two glyphs alternate in a checker pattern
                    text: skin.look.glyphs.charAt((index % 2 + Math.floor(index / 2)) % 2
                        % Math.max(1, skin.look.glyphs.length))
                    font.family: skin.look.cjkSans
                    font.weight: Font.Bold
                    font.pixelSize: Math.max(5, Math.round(hanko.side * 0.34))
                    color: skin.look.alpha(skin.look.accent, 0.70)
                }
            }
        }
    }

    // ── targeting brackets on the two square corners ────────────────────
    Repeater {
        model: skin.look.has("brackets") ? 2 : 0
        delegate: Item {
            id: bracket
            required property int index
            readonly property real arm: skin.look.px(10)
            readonly property real line: Math.max(1, 1.5 * skin.look.k)
            readonly property real inset: Math.max(2, skin.look.px(3))
            readonly property color tone: skin.look.alpha(skin.look.accent, 0.65)
            width: arm
            height: arm
            x: index === 0 ? inset : skin.width - arm - inset
            y: index === 0 ? inset : skin.height - arm - inset
            opacity: bracket.index === 0 ? skin.decorOpacity : skin.tailOpacity
            Rectangle {
                y: bracket.index === 0 ? 0 : bracket.height - height
                width: bracket.arm
                height: bracket.line
                color: bracket.tone
            }
            Rectangle {
                x: bracket.index === 0 ? 0 : bracket.width - width
                width: bracket.line
                height: bracket.arm
                color: bracket.tone
            }
        }
    }

    // ── tick ruler: 14 ticks hanging from the free side, at the tail end ─
    Repeater {
        id: ruler
        model: skin.look.has("ruler") ? 14 : 0
        // Whether the free side's trailing corner is cut: top right on a bottom
        // dock (top right cut) and bottom left on a right dock (bottom left cut).
        readonly property bool cornerCut: !skin.look.diagonal
            || skin.edge === "bottom" || skin.edge === "right"
        readonly property real finish: skin.span - (cornerCut ? skin.look.chamfer + skin.look.px(6) : skin.look.px(16))
        delegate: Rectangle {
            required property int index
            readonly property real along: ruler.finish - (13 - index) * skin.look.px(4)
            readonly property real reach: Math.max(2, skin.look.px(index % 4 === 0 ? 6 : 3))
            readonly property real line: Math.max(1, Math.round(skin.look.k))
            width: skin.horizontal ? line : reach
            height: skin.horizontal ? reach : line
            x: skin.horizontal ? along : skin.edge === "left" ? skin.width - width : 0
            y: !skin.horizontal ? along : skin.edge === "top" ? skin.height - height : 0
            color: skin.look.alpha(skin.look.accent, 0.50)
            opacity: skin.tailOpacity
        }
    }

    // ── rune tag, in the lead end ───────────────────────────────────────
    Text {
        visible: skin.look.has("runes") && skin.look.glyphs.length > 0
        text: skin.look.glyphs
        x: skin.horizontal ? Math.round((skin.look.lead - width) / 2 + skin.look.px(3))
            : Math.round((skin.width - width) / 2)
        y: skin.horizontal ? Math.round((skin.height - height) / 2)
            : Math.round((skin.look.lead - height) / 2 + skin.look.px(3))
        rotation: skin.horizontal ? 0 : 90
        font.family: skin.look.runeFamily
        font.pixelSize: Math.max(6, skin.look.px(9))
        font.letterSpacing: skin.look.k
        color: skin.look.alpha(skin.look.accent, 0.60)
        opacity: skin.decorOpacity
    }
}
