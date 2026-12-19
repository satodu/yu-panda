import QtQuick
import QtQuick.Effects
import "../parts"
import "../summary.js" as Summary
import "../launcherlib/config.js" as Config

// Launcher: this style's options for the app launcher.
Item {
    id: page

    property var look
    property var panel

    readonly property var value: page.panel.launcher
    readonly property real leftWidth: Math.round((page.width - 24) * 0.505)
    readonly property real rightX: page.leftWidth + 24
    readonly property real rightWidth: page.width - page.rightX

    readonly property real previewH: 220
    readonly property real shift: page.previewH + 24

    implicitHeight: 700 + page.shift

    function set(key, value) { page.panel.setLauncher(key, value); }

    PageHeader {
        width: parent.width
        look: page.look
        title: page.look.t("Launcher")
        subtitle: page.look.t("These options apply only to the %1 style.", [page.look.style.name])
        resettable: true
        onReset: page.panel.resetLauncher()
    }

    // ── preview: a miniature of this style's launcher, live with the options ──
    readonly property bool fullMode: page.value.mode === "fullscreen"
    readonly property bool sideOn: page.value.hero || page.value.media || page.value.bluetooth
    readonly property real iconK: Config.ICON_SCALES[page.value.iconSize] || 1
    readonly property real panelR: page.look.adw ? 15 : page.look.ink ? 18 : 0
    readonly property real cardR: page.look.adw ? 12 : page.look.ink ? 14 : 0
    readonly property real iconR: page.look.adw ? 6 : page.look.ink ? 999 : 0
    readonly property real pillR: page.look.brutal || page.look.galdr ? 0 : 999

    Item {
        id: preview
        objectName: "launcher-preview"
        x: 0
        y: 157
        width: page.width
        height: page.previewH

        Plate {
            anchors.fill: parent
            look: page.look
            fill: page.look.card
            stroke: page.look.line
            line: page.look.galdr ? 1 : 0
            corner: page.cardR
            facet: page.look.galdr ? page.look.cardCut : 0
        }

        Item {
            id: screen
            x: 14; y: 14
            width: preview.width - 28
            height: preview.height - 28
            readonly property real colW: Math.round(width * 0.27)
            readonly property real gridW: page.sideOn ? width - colW - 12 : width

            Plate {
                anchors.fill: parent
                look: page.look
                fill: page.look.surface
                corner: page.cardR
                facet: page.look.galdr ? page.look.cardCut : 0
            }

            // decoration: a small mark of the style, none in Adwaita
            Item {
                objectName: "preview-decor"
                anchors.fill: parent
                visible: page.value.decor && !page.look.adw
                Rectangle {
                    visible: page.look.ink
                    x: screen.width - 42; y: 6; width: 34; height: 34; radius: 17
                    color: page.look.alpha(page.look.accent, 0.35)
                }
                Rectangle {
                    visible: page.look.galdr
                    x: 0; y: 0; width: 12; height: 2; color: page.look.accent
                }
                Rectangle {
                    visible: page.look.galdr
                    x: 0; y: 0; width: 2; height: 12; color: page.look.accent
                }
                Repeater {
                    model: page.look.brutal ? 5 : 0
                    Rectangle {
                        required property int index
                        x: 6 + index * 7; y: screen.height - 6; width: 3; height: 3
                        color: page.look.lineStrong
                    }
                }
            }

            // ── centred: a narrow panel, and the column on the right ──
            Item {
                id: panel
                objectName: "preview-panel"
                readonly property real panelW: screen.width * (page.sideOn ? 0.46 : 0.40)
                width: panelW
                height: screen.height
                x: page.sideOn ? screen.width * 0.08 : (screen.width - panelW) / 2
                opacity: page.fullMode ? 0 : 1
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: page.look.hoverMs } }
                Behavior on x { NumberAnimation { duration: page.look.moveMs } }
                Behavior on width { NumberAnimation { duration: page.look.moveMs } }

                Plate {
                    x: page.look.brutal ? 4 : 0
                    y: page.look.brutal ? 4 : 0
                    width: parent.width
                    height: parent.height
                    visible: page.look.brutal
                    look: page.look
                    fill: page.look.lineStrong
                    corner: 0
                }
                Plate {
                    anchors.fill: parent
                    look: page.look
                    fill: page.look.card
                    stroke: page.look.brutal ? page.look.lineStrong : page.look.line
                    line: page.look.brutal || page.look.galdr ? 1 : 0
                    corner: page.panelR
                    facet: page.look.galdr ? page.look.cardCut : 0
                }
                // search field with a magnifier
                Plate {
                    x: 10; y: 10
                    width: panel.width - 20
                    height: 22
                    look: page.look
                    fill: page.look.raised
                    corner: page.pillR
                    facet: page.look.galdr ? 5 : 0
                    Rectangle {
                        x: 9; y: 6; width: 8; height: 8; radius: 4
                        color: "transparent"
                        border.width: 1.5
                        border.color: page.look.muted
                    }
                    Rectangle {
                        x: 16; y: 13; width: 5; height: 2; color: page.look.muted
                        rotation: 45; transformOrigin: Item.Left
                    }
                    Block { x: 28; y: 9; width: 50; height: 4; color: page.look.muted }
                }
                // app rows
                Column {
                    x: 10; y: 42
                    width: panel.width - 20
                    spacing: 5
                    Repeater {
                        model: [0.62, 0.46, 0.54, 0.38]
                        Item {
                            required property double modelData
                            required property int index
                            width: parent.width
                            height: 20
                            Plate {
                                x: 0; y: 0
                                width: 20 * page.iconK; height: width
                                look: page.look
                                fill: index === 0 ? page.look.accent : page.look.tile
                                corner: page.iconR
                                facet: page.look.galdr ? 3 : 0
                            }
                            Block {
                                x: 28; y: 7
                                width: (parent.width - 36) * modelData; height: 6
                            }
                        }
                    }
                }
            }

            // ── fullscreen: a search line and a grid of tiles ──
            Item {
                id: full
                objectName: "preview-fullscreen"
                width: screen.width
                height: screen.height
                opacity: page.fullMode ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: page.look.hoverMs } }

                Plate {
                    x: (screen.gridW - width) / 2; y: 4
                    width: screen.gridW * 0.5
                    height: 22
                    look: page.look
                    fill: page.look.raised
                    corner: page.pillR
                    facet: page.look.galdr ? 5 : 0
                    Rectangle {
                        x: 9; y: 6; width: 8; height: 8; radius: 4
                        color: "transparent"
                        border.width: 1.5
                        border.color: page.look.muted
                    }
                    Rectangle {
                        x: 16; y: 13; width: 5; height: 2; color: page.look.muted
                        rotation: 45; transformOrigin: Item.Left
                    }
                    Block { x: 28; y: 9; width: 60; height: 4; color: page.look.muted }
                }
                Grid {
                    id: grid
                    readonly property real cell: Math.min(74, (screen.gridW - 40) / 6)
                    x: (screen.gridW - width) / 2
                    y: 40
                    columns: 6
                    spacing: 8
                    Repeater {
                        model: 12
                        Item {
                            required property int index
                            width: grid.cell
                            height: 66
                            Plate {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 0
                                width: 40 * page.iconK; height: width
                                look: page.look
                                fill: index === 0 ? page.look.accent : page.look.tile
                                corner: page.iconR
                                facet: page.look.galdr ? 4 : 0
                            }
                            Block {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 40 * page.iconK + 8
                                width: Math.min(parent.width - 12, 44); height: 5
                            }
                        }
                    }
                }
            }

            // ── the column on the right, stuck to the edge ──
            Column {
                objectName: "preview-column"
                visible: page.sideOn
                x: screen.width - screen.colW
                y: 0
                width: screen.colW
                spacing: 6

                // image, clock and weather
                Item {
                    id: hero
                    objectName: "preview-hero"
                    width: parent.width
                    height: Math.round(screen.height * 0.40)
                    opacity: page.value.hero ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: page.look.hoverMs } }

                    readonly property bool shown: heroPicture.status === Image.Ready
                    Plate {
                        id: heroShape
                        anchors.fill: parent
                        look: page.look
                        fill: page.look.tile
                        corner: page.cardR
                        facet: page.look.galdr ? page.look.cardCut : 0
                        layer.enabled: true
                    }
                    Image {
                        id: heroPicture
                        anchors.fill: parent
                        source: Config.picture(page.value.image, Qt.resolvedUrl(
                            "../launcherassets/hero-" + page.panel.styleId + ".webp"))
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(320, 320)
                        visible: false
                        layer.enabled: true
                    }
                    MultiEffect {
                        anchors.fill: parent
                        visible: hero.shown
                        source: heroPicture
                        maskEnabled: true
                        maskSource: heroShape
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }
                    Plate {
                        x: 8; y: 8
                        width: 46; height: 20
                        look: page.look
                        fill: page.look.alpha(page.look.surface, 0.85)
                        corner: page.pillR
                        facet: page.look.galdr ? 4 : 0
                        Label {
                            anchors.fill: parent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            look: page.look
                            text: "21:40"
                            font.pixelSize: 12
                            font.weight: page.look.strongWeight
                        }
                    }
                }

                // music: cover, two lines, three controls
                Item {
                    id: media
                    objectName: "preview-media"
                    width: parent.width
                    height: Math.round(screen.height * 0.255)
                    opacity: page.value.media ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: page.look.hoverMs } }

                    Plate {
                        anchors.fill: parent
                        look: page.look
                        fill: page.look.card
                        stroke: page.look.line
                        line: page.look.galdr ? 1 : 0
                        corner: page.cardR
                        facet: page.look.galdr ? page.look.cardCut : 0
                    }
                    Plate {
                        id: cover
                        x: 8; y: 8
                        width: parent.height - 16; height: width
                        look: page.look
                        fill: page.look.tile
                        corner: page.iconR
                        facet: page.look.galdr ? 4 : 0
                    }
                    Block { x: cover.x + cover.width + 8; y: 12; width: media.width - cover.width - 24; height: 5 }
                    Block { x: cover.x + cover.width + 8; y: 22; width: (media.width - cover.width - 24) * 0.6; height: 4; color: page.look.muted }
                    Row {
                        x: cover.x + cover.width + 8
                        y: media.height - 15
                        spacing: 6
                        Repeater {
                            model: 3
                            Rectangle {
                                required property int index
                                width: index === 1 ? 8 : 6; height: width; radius: width / 2
                                color: index === 1 ? page.look.accent : page.look.tile
                            }
                        }
                    }
                }

                // bluetooth: a round icon, a line, a battery bar
                Item {
                    id: bluetooth
                    objectName: "preview-bluetooth"
                    width: parent.width
                    height: Math.round(screen.height * 0.255)
                    opacity: page.value.bluetooth ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: page.look.hoverMs } }

                    Plate {
                        anchors.fill: parent
                        look: page.look
                        fill: page.look.card
                        stroke: page.look.line
                        line: page.look.galdr ? 1 : 0
                        corner: page.cardR
                        facet: page.look.galdr ? page.look.cardCut : 0
                    }
                    Rectangle {
                        x: 8; y: (parent.height - 26) / 2
                        width: 26; height: 26; radius: 13
                        color: page.look.alpha(page.look.accent, 0.75)
                    }
                    Block { x: 42; y: 12; width: bluetooth.width - 52; height: 5 }
                    Rectangle {
                        x: 42; y: bluetooth.height - 16
                        width: bluetooth.width - 52; height: 6
                        radius: page.look.brutal ? 0 : 3
                        color: page.look.tile
                        Rectangle {
                            width: parent.width * 0.7; height: parent.height
                            radius: parent.radius
                            color: page.look.accent
                        }
                    }
                }
            }
        }
    }

    // ── layout ──────────────────────────────────────────────────────────
    Heading { y: 157 + page.shift; look: page.look; text: page.look.t("Layout") }

    // one block of a layout drawing
    component Block: Rectangle {
        radius: page.look.galdr ? 0 : page.look.ink ? 4 : 2
        color: page.look.tile
    }

    component LayoutCard: Pressable {
        id: choice

        property string mode
        property string text
        readonly property bool chosen: page.value.mode === choice.mode

        objectName: "mode-" + choice.mode
        width: (page.leftWidth - 16) / 2
        height: 141
        look: page.look
        onAct: page.set("mode", choice.mode)

        Card {
            anchors.fill: parent
            look: page.look
            stroke: choice.chosen ? (page.look.ink ? page.look.text : page.look.accent) : page.look.line
            line: choice.chosen ? 2 : page.look.galdr ? 1 : 0
        }
        Plate {
            x: 24; y: 15
            width: parent.width - 48
            height: 88
            look: page.look
            corner: Math.min(8, page.look.cardRadius)
            facet: 8
            fill: page.look.surface

            // a drawing of the layout, 154 x 88
            Item {
                width: 154; height: 88
                anchors.centerIn: parent

                Item {
                    visible: choice.mode === "centered"
                    anchors.fill: parent
                    Plate {
                        x: 30; y: 16
                        width: 94; height: 56
                        look: page.look
                        corner: 8
                        facet: 6
                        fill: page.look.card
                        stroke: page.look.lineStrong
                        line: page.look.adw ? 0 : 1
                    }
                    Block { x: 31; y: 17; width: 30; height: 54 }
                    Repeater {
                        model: 3
                        Block {
                            required property int index
                            x: 68; y: 26 + index * 14
                            width: 48; height: 7
                            color: index === 0 ? page.look.accent : page.look.tile
                        }
                    }
                }
                Item {
                    visible: choice.mode === "fullscreen"
                    anchors.fill: parent
                    Block { x: 38; y: 8; width: 66; height: 8 }
                    Repeater {
                        model: 12
                        Block {
                            required property int index
                            x: 12 + (index % 4) * 24
                            y: 24 + Math.floor(index / 4) * 20
                            width: 18; height: 14
                            color: index === 0 ? page.look.accent : page.look.tile
                        }
                    }
                    Block { x: 112; y: 24; width: 32; height: 54 }
                }
            }
        }
        Label {
            y: 111
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            look: page.look
            text: choice.text
            color: choice.chosen ? page.look.text : page.look.muted
            font.pixelSize: 12
        }
    }

    Row {
        y: 188 + page.shift
        spacing: 16
        LayoutCard { mode: "centered"; text: page.look.t("Centred") }
        LayoutCard { mode: "fullscreen"; text: page.look.t("Fullscreen") }
    }

    // ── decoration image ────────────────────────────────────────────────
    Heading { x: page.rightX; y: 157 + page.shift; look: page.look; text: page.look.t("Decoration image") }

    Card {
        x: page.rightX; y: 188 + page.shift
        width: page.rightWidth
        height: 141
        look: page.look

        Item {
            id: thumb
            x: 16; y: 16
            width: 108; height: 108
            readonly property bool shown: picture.status === Image.Ready

            Plate {
                id: shape
                anchors.fill: parent
                look: page.look
                corner: Math.min(12, page.look.cardRadius)
                facet: 8
                fill: page.look.tile
                // also the mask of the picture
                layer.enabled: true
            }
            // the empty frame: a sun over two hills
            Item {
                anchors.fill: parent
                visible: !thumb.shown
                Rectangle { x: 71; y: 15; width: 22; height: 22; radius: 11; color: page.look.alpha(page.look.accent, 0.75) }
                Plate {
                    anchors.fill: parent
                    look: page.look
                    facet: 0
                    corner: 0
                    fill: "transparent"
                    Icon {
                        width: 108; height: 108
                        d: "M6 101 L38 55 L62 83 L74 69 L102 101 Z"
                        fill: page.look.muted
                        line: 0
                    }
                }
            }
            Image {
                id: picture
                anchors.fill: parent
                source: Config.picture(page.value.image, Qt.resolvedUrl(
                    "../launcherassets/hero-" + page.panel.styleId + ".webp"))
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(216, 216)
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                objectName: "thumbnail"
                anchors.fill: parent
                visible: thumb.shown
                source: picture
                maskEnabled: true
                maskSource: shape
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }
        Item {
            anchors.left: thumb.right
            anchors.leftMargin: 20
            anchors.right: parent.right
            anchors.rightMargin: 20
            height: parent.height

            Label {
                objectName: "image-name"
                y: 29
                width: parent.width
                elide: Text.ElideMiddle
                look: page.look
                text: page.value.image === "" ? page.look.t("Style's own image")
                    : page.value.image === "none" ? page.look.t("No image") : Summary.fileName(page.value.image)
            }
            Label {
                y: 52
                width: parent.width
                elide: Text.ElideRight
                look: page.look
                text: picture.status === Image.Error || (page.value.image !== "" && page.value.image !== "none"
                        && Config.imageUrl(page.value.image) === "")
                    ? page.look.t("Could not open this image.") : page.look.t("Shown behind the clock and weather.")
                color: page.look.muted
                font.pixelSize: 12
            }
            Row {
                id: imageButtons
                y: 86
                width: parent.width
                spacing: 8
                PushButton {
                    objectName: "image-choose"
                    width: (imageButtons.width - 16) / 3
                    look: page.look
                    text: page.look.t("Choose")
                    primary: true
                    onAct: page.panel.pickImage()
                }
                PushButton {
                    objectName: "image-original"
                    width: (imageButtons.width - 16) / 3
                    look: page.look
                    text: page.look.t("Original")
                    armed: page.value.image !== ""
                    onAct: page.set("image", "")
                }
                PushButton {
                    objectName: "image-remove"
                    width: (imageButtons.width - 16) / 3
                    look: page.look
                    text: page.look.t("Remove")
                    armed: page.value.image !== "none"
                    onAct: page.set("image", "none")
                }
            }
        }
    }

    // ── what to show ────────────────────────────────────────────────────
    Heading { y: 349 + page.shift; look: page.look; text: page.look.t("What to show") }

    Card {
        y: 380 + page.shift
        width: page.leftWidth
        height: 297
        look: page.look

        Column {
            y: 3
            width: parent.width
            Repeater {
                model: [
                    { key: "hero", title: page.look.t("Image, clock and weather"), hint: page.look.t("Card at the top of the column") },
                    { key: "media", title: page.look.t("Music playing"), hint: page.look.t("With previous, pause and next") },
                    { key: "bluetooth", title: page.look.t("Bluetooth device"), hint: page.look.t("Name, active audio and battery") },
                    { key: "files", title: page.look.t("Search files"), hint: page.look.t("In your home folder") },
                    { key: "decor", title: page.look.t("Style decorations"), hint: page.look.t("Seals, runes and washes") }
                ]
                OptionRow {
                    required property var modelData
                    required property int index
                    width: parent.width
                    look: page.look
                    title: modelData.title
                    hint: modelData.hint
                    divided: index < 4
                    checked: page.value[modelData.key] === true
                    control.objectName: "show-" + modelData.key
                    onToggled: value => page.set(modelData.key, value)
                }
            }
        }
    }

    // ── icon size ───────────────────────────────────────────────────────
    Heading { x: page.rightX; y: 349 + page.shift; look: page.look; text: page.look.t("Icon size") }

    Card {
        x: page.rightX; y: 380 + page.shift
        width: page.rightWidth
        height: 157
        look: page.look

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 26
            height: 48
            spacing: 52
            Repeater {
                model: [{ key: "tiny", size: 22 }, { key: "small", size: 32 }, { key: "medium", size: 46 }]
                Plate {
                    required property var modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: modelData.size
                    height: modelData.size
                    look: page.look
                    corner: page.look.ink ? height / 2 : page.look.style.radiusSmall
                    facet: Math.round(height * 0.25)
                    fill: page.value.iconSize === modelData.key ? page.look.accent : page.look.tile
                }
            }
        }
        Choice {
            x: 16; y: 96
            width: parent.width - 32
            look: page.look
            prefix: "size-"
            options: [{ key: "tiny", label: page.look.t("Very small") }, { key: "small", label: page.look.t("Small") },
                { key: "medium", label: page.look.t("Medium") }]
            current: page.value.iconSize
            onChose: key => page.set("iconSize", key)
        }
    }

    // ── web search ──────────────────────────────────────────────────────
    Heading { x: page.rightX; y: 553 + page.shift; look: page.look; text: page.look.t("Web search") }

    Card {
        x: page.rightX; y: 584 + page.shift
        width: page.rightWidth
        height: 93
        look: page.look
        Choice {
            x: 16; y: 26
            width: parent.width - 32
            look: page.look
            prefix: "engine-"
            options: [{ key: "duckduckgo", label: "DuckDuckGo" }, { key: "google", label: "Google" }]
            current: page.value.engine
            onChose: key => page.set("engine", key)
        }
    }
}
