import QtQuick
import QtQuick.Shapes
import shell.services
import "lib/shapes.js" as Shapes

// The optional now-playing block at the end of the plank: cover, title, artist,
// play/pause and next, in the style's voice. A side edge is too narrow for text,
// so it stacks the cover over the two buttons. Hovering it opens Ryoku's music
// card through MusicPreview, as Ryoku's own dock chip does.
Item {
    id: np

    required property var look
    required property string edge
    // Whether the dock is on screen for real: false when hidden, off, or framed
    // by the Stage Editor. The music card and the playback clock follow it.
    property bool live: true

    readonly property bool horizontal: np.look.horizontal
    readonly property var player: Media.player
    readonly property string title: Music.title
    readonly property string artist: Music.artist
    // file:// or empty, never a web address
    readonly property string artUrl: Music.coverFor(np.player)

    // ink styles draw blots, chamfered ones cut crystals, the rest squares
    readonly property bool runes: np.look.has("runes")

    // Where the content starts across the plank: in line with the app icons.
    readonly property real crossAt: np.edge === "top" || np.edge === "left" ? np.look.band : np.look.pad
    readonly property real side: np.look.iconSize
    readonly property real buttonSide: np.horizontal ? Math.max(10, np.look.px(22))
        : Math.max(10, Math.floor((np.look.iconSize - np.look.mediaSpacing) / 2))

    // ── the style's transition, on a new track ──────────────────────────
    property real reveal: 1
    property real sweep: 1
    function play() {
        entrance.stop();
        light.stop();
        np.sweep = 1;
        if (np.look.appearMs <= 0) {
            np.reveal = 1;
            return;
        }
        np.reveal = 0;
        entrance.start();
        if (np.look.facet)
            light.start();
    }
    NumberAnimation {
        id: entrance
        target: np
        property: "reveal"
        from: 0
        to: 1
        duration: np.look.appearMs
        easing.type: np.look.appearCurve
    }
    SequentialAnimation {
        id: light
        PauseAnimation { duration: Math.round(np.look.appearMs * 0.6) }
        NumberAnimation {
            target: np
            property: "sweep"
            from: 0
            to: 1
            duration: Math.max(1, np.look.sweepMs)
            easing.type: Easing.InOutCubic
        }
    }
    onTitleChanged: np.play()

    // ── the music card ──────────────────────────────────────────────────
    // Only the block that opened it may close it: the state is shared by every
    // monitor and by Ryoku's own dock.
    property bool holding: false
    function syncPreview() {
        // read the handler itself: this runs from its change signal
        if (hover.hovered && np.live && Media.present) {
            const c = np.mapToGlobal(np.width / 2, np.height / 2);
            MusicPreview.gx = c.x;
            MusicPreview.gy = c.y;
            MusicPreview.edge = np.edge;
            MusicPreview.margin = np.look.extent + 14;
            MusicPreview.hovered = true;
            np.holding = true;
        } else {
            np.release();
        }
    }
    function release() {
        if (!np.holding)
            return;
        np.holding = false;
        MusicPreview.hovered = false;
    }
    onLiveChanged: np.syncPreview()
    onEdgeChanged: np.syncPreview()
    HoverHandler {
        id: hover
        onHoveredChanged: np.syncPreview()
    }

    // ── the playback clock, only while the tick marks show ──────────────
    readonly property bool showTicks: np.runes && np.look.mediaText > 0 && np.side >= 30
    readonly property bool wantsClock: np.live && np.showTicks
    onWantsClockChanged: Music.hold(np, np.wantsClock)

    Component.onCompleted: {
        Music.hold(np, np.wantsClock);
        np.play();
    }
    Component.onDestruction: {
        np.release();
        Music.hold(np, false);
    }

    // The outline of a w x h piece in this style, `shown` of it uncovered.
    function outline(w, h, cut, shown, seed) {
        if (np.look.ink)
            return Shapes.blob(w / 2, h / 2, w / 2.16, h / 2.16, seed, 0.9, 0.18);
        const all = Shapes.chamfer(w, h, np.look.chamfered ? cut : 0, np.look.diagonal);
        return Shapes.path(shown >= 1 || !np.look.facet ? all
            : Shapes.wiped(all, true, w, h, shown * (w + h)));
    }

    // A play, pause or next sign drawn into an s x s box.
    function sign(name, s) {
        const f = v => (v * s).toFixed(2);
        const poly = pts => "M " + pts.map(p => f(p[0]) + " " + f(p[1])).join(" L ") + " Z ";
        if (name === "pause")
            return poly([[0.18, 0.12], [0.40, 0.12], [0.40, 0.88], [0.18, 0.88]])
                + poly([[0.60, 0.12], [0.82, 0.12], [0.82, 0.88], [0.60, 0.88]]);
        if (name === "next")
            return poly([[0.12, 0.14], [0.66, 0.50], [0.12, 0.86]])
                + poly([[0.70, 0.14], [0.88, 0.14], [0.88, 0.86], [0.70, 0.86]]);
        return poly([[0.22, 0.10], [0.88, 0.50], [0.22, 0.90]]);
    }

    component Button: Item {
        id: button
        property string glyph: "play"
        property bool main: false
        property bool usable: true
        signal act()

        width: np.buttonSide
        height: np.buttonSide
        opacity: button.usable ? 1 : 0.35

        // the flat plate of the main button in the cut style
        readonly property bool solid: button.main && np.look.cut

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: button.solid ? np.look.alpha(np.look.accent, over.hovered ? 0.82 : 1)
                    : np.look.alpha(np.look.accent, over.hovered ? 0.30 : button.main ? 0.18 : 0)
                strokeColor: "transparent"
                PathSvg { path: np.outline(button.width, button.height, np.look.px(6), 1, button.main ? 5 : 9) }
            }
        }
        Shape {
            anchors.centerIn: parent
            width: Math.round(button.width * 0.46)
            height: width
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: button.solid ? np.look.surface : button.main ? np.look.accent : np.look.text
                strokeColor: "transparent"
                PathSvg { path: np.sign(button.glyph, Math.round(button.width * 0.46)) }
            }
        }
        HoverHandler {
            id: over
            enabled: button.usable
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            enabled: button.usable
            onTapped: button.act()
        }
    }

    // Everything but the buttons takes part in the track transition.
    Item {
        id: sheet
        anchors.fill: parent
        // "settle": rises slowly while it fades in
        opacity: np.look.settle ? np.reveal : 1
        transform: Translate { y: np.look.settle ? (1 - np.reveal) * np.look.px(8) : 0 }

        // ── cover ───────────────────────────────────────────────────────
        // "cut": a straight edge uncovers it from the left
        Item {
            id: sleeve
            x: np.horizontal ? np.look.mediaLead : np.crossAt
            y: np.horizontal ? np.crossAt : np.look.mediaLead
            width: np.look.cut ? Math.round(np.side * np.reveal) : np.side
            height: np.side
            clip: np.look.cut && np.reveal < 1

            Item {
                width: np.side
                height: np.side

                // the picture, drawn only as the fill of the outline below
                Item {
                    id: picture
                    anchors.fill: parent
                    visible: false
                    layer.enabled: art.status === Image.Ready
                    layer.smooth: true
                    clip: true
                    Image {
                        id: art
                        anchors.fill: parent
                        source: np.artUrl
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: Math.round(np.side * 2)
                        sourceSize.height: Math.round(np.side * 2)
                        asynchronous: true
                        smooth: true
                    }
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: np.look.alpha(np.look.ink ? np.look.secondary : np.look.accent, 0.20)
                        fillItem: art.status === Image.Ready ? picture : null
                        strokeColor: "transparent"
                        PathSvg { path: np.outline(np.side, np.side, np.look.px(10), np.reveal, 41) }
                    }
                    // spatter beside the ink blot
                    ShapePath {
                        fillColor: np.look.alpha(np.look.accent, 0.40)
                        strokeColor: "transparent"
                        PathSvg {
                            path: np.look.ink ? Shapes.blob(np.side * 0.93, np.side * 0.12, np.look.k * 2.4,
                                    np.look.k * 2.2, 3, 0.7, 0.4) + " " + Shapes.blob(np.side * 0.06,
                                    np.side * 0.90, np.look.k * 1.6, np.look.k * 1.5, 8, 0.7, 0.4) : "M 0 0"
                        }
                    }
                }

                // Qt's software renderer ignores image fills: show it square.
                Image {
                    visible: GraphicsInfo.api === GraphicsInfo.Software
                    anchors.fill: parent
                    source: visible ? np.artUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: art.sourceSize
                    asynchronous: true
                    clip: true
                }

                // no cover: a single character stands in for it
                Text {
                    visible: art.status !== Image.Ready
                    anchors.centerIn: parent
                    text: np.runes ? "ᛋ" : "音"
                    font.family: np.runes ? np.look.runeFamily : np.look.ink ? np.look.cjkSerif : np.look.cjkSans
                    font.pixelSize: Math.max(8, Math.round(np.side * 0.46))
                    font.weight: np.look.cut ? Font.Bold : Font.Normal
                    color: np.look.cut ? np.look.accent : np.look.alpha(np.look.text, 0.70)
                    opacity: np.look.facet ? np.reveal : 1
                }
            }
        }

        // ── title and artist, on a horizontal dock only ─────────────────
        Item {
            id: words
            visible: np.look.mediaText > 0
            x: np.look.mediaLead + np.side + np.look.mediaSpacing * 2
            y: np.crossAt
            width: np.look.cut ? Math.round(np.look.mediaText * np.reveal) : np.look.mediaText
            height: np.side
            clip: true
            opacity: np.look.facet ? np.reveal : 1

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: np.look.mediaText

                // a small line in the style's script: music in katakana, or runes
                Text {
                    visible: (np.look.cut || np.runes) && np.side >= 36
                    text: np.runes ? "ᛋᛟᛝ" : "オンガク"
                    font.family: np.runes ? np.look.runeFamily : np.look.cjkSans
                    font.pixelSize: Math.max(7, np.look.px(8))
                    font.letterSpacing: 2 * np.look.k
                    font.weight: Font.Bold
                    color: np.look.accent
                }
                Text {
                    width: parent.width
                    // capitals in the cut style, the title's own case elsewhere
                    text: np.look.cut ? np.look.label(np.title) : np.title
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    elide: Text.ElideRight
                    color: np.look.text
                    font.family: np.look.family
                    font.pixelSize: Math.max(9, np.look.px(np.look.settle ? 12 : 11))
                    font.weight: np.look.cut ? Font.Bold : np.look.settle ? np.look.fontWeight : Font.DemiBold
                    font.letterSpacing: np.look.letterSpacing * 0.3 * np.look.k
                }
                Text {
                    visible: np.artist.length > 0 && np.side >= 26
                    width: parent.width
                    text: np.artist
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    elide: Text.ElideRight
                    color: np.look.alpha(np.look.text, 0.72)
                    font.family: np.look.family
                    font.pixelSize: Math.max(8, np.look.px(10))
                    font.weight: np.look.settle ? Font.Light : Font.Normal
                    font.letterSpacing: np.look.settle ? np.look.k : 0
                }
                // progress as ticks, lit up to where the track is
                Row {
                    id: ticks
                    visible: np.showTicks
                    readonly property int count: Math.max(6, Math.floor(np.look.mediaText / Math.max(4, np.look.px(6))))
                    readonly property int lit: Music.duration > 0
                        ? Math.round(count * Math.max(0, Math.min(1, Music.position / Music.duration))) : 0
                    topPadding: np.look.px(2)
                    spacing: Math.max(4, np.look.px(6)) - Math.max(1, Math.round(np.look.k))
                    Repeater {
                        model: ticks.visible ? ticks.count : 0
                        delegate: Item {
                            required property int index
                            width: Math.max(1, Math.round(np.look.k))
                            height: Math.max(3, np.look.px(5))
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: parent.index % 4 === 0 ? parent.height : Math.round(parent.height * 0.6)
                                color: parent.index < ticks.lit ? np.look.accent : np.look.alpha(np.look.text, 0.28)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── transport ───────────────────────────────────────────────────────
    Row {
        spacing: np.look.mediaSpacing / 2
        x: np.horizontal ? np.width - np.look.mediaTrail - width
            : np.crossAt + Math.round((np.side - width) / 2)
        y: np.horizontal ? np.crossAt + Math.round((np.side - height) / 2)
            : np.look.mediaLead + np.side + np.look.mediaSpacing

        Button {
            main: true
            glyph: Media.playing ? "pause" : "play"
            usable: np.player !== null && np.player.canTogglePlaying
            onAct: Media.toggle()
        }
        Button {
            glyph: "next"
            usable: np.player !== null && np.player.canGoNext
            onAct: if (np.player && np.player.canGoNext) np.player.next()
        }
    }

    // "facet": one light bar crosses the block after the reveal
    Shape {
        visible: np.look.facet && np.sweep > 0 && np.sweep < 1
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: np.look.alpha(np.look.accent, 0.20)
            strokeColor: "transparent"
            PathSvg {
                path: {
                    if (!np.look.facet || np.sweep <= 0 || np.sweep >= 1)
                        return "M 0 0";
                    const bandW = np.look.px(18);
                    const head = np.sweep * (np.width + np.height + bandW);
                    return Shapes.path(Shapes.band(Shapes.chamfer(np.width, np.height, 0, true),
                        np.horizontal, np.width, np.height, head - bandW, head));
                }
            }
        }
    }
}
