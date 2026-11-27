import QtQuick
import Ryoku.Ui.Singletons

// Everything the dock derives from the active yu-panda style: scaled sizes,
// scheme colours, type and motion. Parts read this and never the style itself.
//
// The style contract's numbers are sized for notification cards. At the
// reference icon size (44) the dock uses:
//   plank padding   padding x 0.25   (OB 7, Galdr 7, Shizuka 8)
//   gap per icon    gap x 0.375      (OB 6, Galdr 6, Shizuka 8)
//   radius, radiusSmall, chamferSize: x 1, capped by the plank thickness
//   tag padding     fixed 10 x 6
// All of them then scale with the icon size (k = iconSize / 44).
QtObject {
    id: root

    // The style object (styles/<id>/Style.qml).
    required property var style
    // Icon size asked for, room along the edge, and the number of apps.
    required property real wantedSize
    required property real room
    required property int appCount
    required property string edge
    // Detached from the screen edge by a small gap, every corner shaped.
    property bool floating: false
    // Whether the now-playing block is on the plank.
    property bool hasMedia: false

    function val(name, fallback) {
        const v = root.style ? root.style[name] : undefined;
        return v === undefined || v === null ? fallback : v;
    }

    readonly property bool horizontal: root.edge === "top" || root.edge === "bottom"

    // ── shape and decoration ────────────────────────────────────────────
    readonly property bool chamfered: root.val("shape", "rect") === "chamfer"
    readonly property bool diagonal: root.val("chamferCorners", "all") === "diagonal"
    readonly property string motion: String(root.val("motionKind", "cut"))
    readonly property bool cut: root.motion === "cut"
    readonly property bool facet: root.motion === "facet"
    readonly property bool settle: root.motion === "settle"
    readonly property bool ink: root.val("indicator", "bar") === "ink"
    readonly property string decor: " " + String(root.val("decor", "")) + " "
    function has(token) { return root.decor.indexOf(" " + token + " ") >= 0; }
    readonly property string glyphs: String(root.val("decorGlyphs", ""))

    // ── sizes at the reference icon size ────────────────────────────────
    readonly property real basePad: Math.max(3, root.val("padding", 28) * 0.25)
    readonly property real baseGap: Math.max(2, root.val("gap", 16) * 0.375)
    readonly property real baseChamfer: root.chamfered ? root.val("chamferSize", 0) : 0
    // Plank ends: room for the decorations before the first and after the last app.
    readonly property real baseLead: root.has("runes") ? root.baseChamfer + 50
        : root.has("halftone") ? 40
        : root.has("ink") ? 32 : root.basePad * 2
    // Next to the now-playing block the tail grows to hold its own marks: the
    // whole tick ruler, and on a side edge the whole ghost glyph.
    readonly property real baseTail: root.has("hanko") ? 40
        : root.has("ruler") ? root.baseChamfer + (root.hasMedia ? 66 : 22)
        : root.has("ink") ? (root.hasMedia && !root.horizontal ? 58 : 42) : root.basePad * 2

    // ── the now-playing block, at the reference icon size ───────────────
    // Along a horizontal plank: lead, cover, 2 spacings, text, spacing, two
    // buttons, trail. Along a side edge: lead, cover, spacing, button, trail.
    readonly property real baseMediaLead: 8
    readonly property real baseMediaSpacing: 4
    readonly property real baseMediaTrail: 6
    readonly property real baseMediaFixed: !root.hasMedia ? 0
        : root.horizontal ? root.baseMediaLead + 44 + root.baseMediaSpacing * 3.5 + 44 + root.baseMediaTrail
        : root.baseMediaLead + 44 + root.baseMediaSpacing + 22 + root.baseMediaTrail
    // Room for the title. It gives way first, from 112 down to 76, and only then
    // do the icons shrink.
    readonly property real baseMediaText: !root.hasMedia || !root.horizontal ? 0
        : Math.max(76, Math.min(112, 44 * root.room / Math.max(1, root.wanted) - root.baseRun))

    // The icon size, shrunk when the plank would not fit along the edge.
    readonly property real wanted: root.wantedSize * root.val("iconScale", 1)
    readonly property real baseRun: root.baseLead + root.baseTail
        + root.appCount * (44 + root.baseGap) + root.baseMediaFixed
    readonly property real baseLength: root.baseRun + root.baseMediaText
    readonly property real iconSize: Math.max(12, Math.min(root.wanted,
        Math.floor(44 * root.room / Math.max(1, root.baseLength))))
    readonly property real k: root.iconSize / 44
    function px(n) { return Math.round(n * root.k); }

    readonly property real pad: root.px(root.basePad)
    readonly property real gap: root.px(root.baseGap)
    // The strip between the icons and the screen edge: indicator and count marks.
    readonly property real band: Math.max(8, root.px(11))
    readonly property real depth: Math.round(root.pad + root.iconSize + root.band)
    // Space between the screen edge and the plank, and how far in it reaches.
    readonly property real edgeGap: root.floating ? Math.max(4, root.px(8)) : 0
    readonly property real extent: root.depth + root.edgeGap
    // One app's slot along the plank: the icon and its share of the gaps.
    readonly property real slot: Math.round(root.iconSize + root.gap)
    readonly property real lead: root.px(root.baseLead)
    // Next to the block, measured so rounding never pushes a ruler tick into it.
    readonly property real tail: root.hasMedia && root.has("ruler")
        ? root.chamfer + root.px(6) + 13 * root.px(4) + Math.max(2, root.px(4))
        : root.px(root.baseTail)
    readonly property real mediaLead: root.px(root.baseMediaLead)
    readonly property real mediaSpacing: root.px(root.baseMediaSpacing)
    readonly property real mediaTrail: root.px(root.baseMediaTrail)
    readonly property real mediaText: root.px(root.baseMediaText)
    readonly property real mediaLength: !root.hasMedia ? 0
        : root.px(root.baseMediaFixed) + root.mediaText
    readonly property real radius: Math.min(root.px(root.val("radius", 4)), root.depth * 0.45)
    readonly property real radiusSmall: root.px(root.val("radiusSmall", 4))
    readonly property real chamfer: Math.min(root.px(root.baseChamfer), root.depth * 0.35)
    readonly property int shadowLevel: root.val("shadowLevel", 0)
    // The name tag's shadow (the plank casts none): offset along the edge and
    // away from it.
    readonly property real shadow: root.chamfered || root.shadowLevel <= 0 ? 0
        : root.shadowLevel >= 2 ? Math.max(2, root.px(4)) : Math.max(1, root.px(2))
    readonly property real shadowX: root.edge === "right" ? -root.shadow : root.shadow
    readonly property real shadowY: root.edge === "bottom" ? -root.shadow : root.shadow

    // How far a magnified icon grows past its resting size.
    readonly property real magnifyBy: 0.22
    readonly property real magnifyNear: 0.08

    // ── colour: role names only, resolved on the user's scheme ──────────
    readonly property color accent: Tokens.role(root.val("accentRole", "primary"), Tokens.sun)
    readonly property color surface: Tokens.role(root.val("surfaceRole", "surface"), Tokens.paper)
    readonly property color secondary: Tokens.role(root.val("secondaryRole", "secondary"), Tokens.inkDim)
    readonly property color text: Tokens.ink
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    readonly property color shadowColor: root.alpha(root.accent, root.shadowLevel >= 2 ? 0.45 : 0.15)

    // ── type ────────────────────────────────────────────────────────────
    readonly property var installed: Qt.fontFamilies()
    // First installed family of a list, "" when none is.
    function pickFamily(list) {
        for (let i = 0; i < list.length; i++)
            if (root.installed.indexOf(list[i]) >= 0)
                return list[i];
        return "";
    }
    readonly property string family: root.pickFamily([root.val("fontFamily", "")]) || Tokens.ui
    readonly property string cjkSerif: root.pickFamily(["Shippori Mincho", "Noto Serif CJK JP",
        "Noto Sans CJK JP", "Source Han Serif JP", "IPAexMincho"]) || Tokens.jp
    readonly property string cjkSans: root.pickFamily(["Noto Sans CJK JP", "Source Han Sans JP",
        "IPAexGothic", "Noto Serif CJK JP"]) || Tokens.jp
    readonly property string runeFamily: root.pickFamily(["Noto Sans Runic"])
    readonly property int fontWeight: root.val("fontWeight", 500)
    readonly property real letterSpacing: root.val("letterSpacing", 1)
    function label(s) { return root.val("uppercaseLabels", false) ? String(s).toUpperCase() : String(s); }

    // ── motion ──────────────────────────────────────────────────────────
    // Tokens.dur() zeroes every duration under reduced motion.
    function ms(base, cap) {
        return Tokens.dur(Math.round(Math.min(cap, base * root.val("motionScale", 1))));
    }
    readonly property int appearMs: root.cut ? root.ms(280, 1200)
        : root.facet ? root.ms(420, 1200) : root.ms(520, 1200)
    readonly property int sweepMs: root.ms(520, 900)
    readonly property int slideMs: root.ms(170, 480)
    readonly property int hoverMs: root.ms(180, 520)
    readonly property int tagMs: root.ms(200, 500)
    readonly property int bloomMs: root.ms(520, 1200)
    readonly property int appearCurve: root.cut ? Easing.OutExpo
        : root.facet ? Easing.InOutSine : Easing.OutCubic
}
