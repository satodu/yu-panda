import QtQuick
import "../parts"
import "../summary.js" as Summary

// Estilo: the three styles, their colours, and what this style has set.
Item {
    id: page

    property var look
    property var panel

    readonly property var blurbs: ({
        "oriental-brutalismo": page.look.t("Dark, editorial and dry"),
        "galdr": page.look.t("Nordic, angular and cold"),
        "shizuka": page.look.t("Paper, ink and calm"),
        "adwaita": page.look.t("Soft, rounded and flat")
    })

    implicitHeight: summary.y + summary.height + 24

    // the translator handed to summary.js; reading the language here makes the
    // summaries follow it
    function words(text, args) { return page.look.t(text, args); }

    PageHeader {
        id: header
        width: parent.width
        look: page.look
        title: page.look.t("Style")
        subtitle: page.look.t("Pick the style first. The components and their options change with it.")
    }

    // three and a bit cards show at once, so the next one is cut at the edge
    readonly property real gap: 17
    readonly property real cardW: (cards.width - 3 * page.gap) / 3.3
    readonly property real stepW: cardW + gap
    readonly property int maxStart: Math.max(0, page.panel.styleIds.length - 3)
    readonly property real maxX: Math.max(0, strip.width - cards.width)
    property int start: 0

    // a card counts as in view when at least half of it shows
    function inView(i) {
        const a = i * page.stepW;
        const shown = Math.min(a + page.cardW, cards.contentX + cards.width) - Math.max(a, cards.contentX);
        return shown >= page.cardW / 2;
    }

    function slide(to) {
        page.start = Math.max(0, Math.min(page.maxStart, to));
        slideAnim.to = Math.min(page.start * page.stepW, page.maxX);
        slideAnim.restart();
    }

    // the style in use is in view when the page opens
    Component.onCompleted: {
        page.start = Math.max(0, Math.min(page.maxStart, page.panel.styleIds.indexOf(page.panel.styleId)));
        cards.contentX = Math.min(page.start * page.stepW, page.maxX);
    }
    onStepWChanged: cards.contentX = Math.min(page.start * page.stepW, page.maxX)

    NumberAnimation {
        id: slideAnim
        target: cards
        property: "contentX"
        duration: page.look.brutal ? 0 : 220
        easing.type: Easing.OutCubic
    }

    Flickable {
        id: cards
        objectName: "style-slider"
        y: header.height + 23
        width: parent.width
        height: strip.height
        contentWidth: strip.width
        contentHeight: strip.height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        onMovementEnded: page.slide(Math.round(contentX / page.stepW))

        Row {
            id: strip
            spacing: page.gap

            Repeater {
                model: page.panel.styleIds

                Card {
                    id: entry
                    required property string modelData
                    readonly property var subject: page.panel.styleObject(modelData)
                    readonly property bool inUse: page.panel.styleId === modelData

                    width: page.cardW
                    height: preview.height + 133
                    look: page.look

                    StylePreview {
                        id: preview
                        x: 12; y: 11
                        width: parent.width - 24
                        height: implicitHeight
                        look: page.look
                        subject: entry.subject
                    }
                    Text {
                        x: 16
                        y: preview.y + preview.height + 12
                        width: parent.width - 32
                        height: 24
                        verticalAlignment: Text.AlignVCenter
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 11
                        text: page.look.galdr ? page.look.caps(entry.subject.name) : entry.subject.name
                        textFormat: Text.PlainText
                        color: page.look.text
                        renderType: page.look.headRender
                        font.family: page.look.ink ? page.look.family : page.look.display
                        font.weight: page.look.ink ? Font.Normal : page.look.headWeight
                        font.pixelSize: page.look.galdr ? 22 : page.look.ink ? 16 : 15
                    }
                    Label {
                        x: 16
                        y: preview.y + preview.height + 42
                        width: parent.width - 32
                        elide: Text.ElideRight
                        look: page.look
                        text: page.blurbs[entry.modelData] || ""
                        color: page.look.muted
                        font.pixelSize: 12
                    }
                    PushButton {
                        objectName: "use-" + entry.modelData
                        x: 16
                        y: preview.y + preview.height + 80
                        width: parent.width - 32
                        look: page.look
                        text: entry.inUse ? page.look.t("In use") : page.look.t("Use this style")
                        primary: entry.inUse
                        armed: !page.panel.themeBusy
                        onAct: page.panel.chooseStyle(entry.modelData)
                    }
                }
            }
        }
    }

    // the carousel bar under the cards: previous, one dot per style, next. The
    // arrows are off, not hidden, when there is nowhere to go.
    Row {
        id: carousel
        y: cards.y + cards.height + 4
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        Pressable {
            id: prev
            objectName: "style-prev"
            width: 28
            height: 28
            look: page.look
            ringRadius: page.look.adw || page.look.ink ? 14 : 0
            ringCut: 4
            armed: cards.contentX > 0.5
            opacity: armed ? 1 : 0.3
            onAct: page.slide(page.start - 1)
            Plate {
                anchors.fill: parent
                look: page.look
                corner: page.look.adw || page.look.ink ? 14 : 0
                facet: 4
                fill: page.look.alpha(page.look.text, prev.hovered ? 0.10 : 0)
                Behavior on fill { ColorAnimation { duration: page.look.hoverMs } }
            }
            Poly {
                anchors.centerIn: parent
                width: 18
                height: 18
                d: "M11 4 L6 9 L11 14"
                stroke: page.look.text
                line: 1.6
            }
        }

        // one dot per style; lit where the card is in view
        Item {
            width: dots.implicitWidth
            height: 28

            Row {
                id: dots
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Repeater {
                    model: page.panel.styleIds

                    Item {
                        id: dot
                        required property int index
                        width: 8
                        height: 8

                        Rectangle {
                            anchors.fill: parent
                            radius: 4
                            color: page.inView(dot.index) ? page.look.text : page.look.alpha(page.look.text, 0.25)
                        }
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.slide(dot.index)
                        }
                    }
                }
            }
        }

        Pressable {
            id: next
            objectName: "style-next"
            width: 28
            height: 28
            look: page.look
            ringRadius: page.look.adw || page.look.ink ? 14 : 0
            ringCut: 4
            armed: cards.contentX < page.maxX - 0.5
            opacity: armed ? 1 : 0.3
            onAct: page.slide(page.start + 1)
            Plate {
                anchors.fill: parent
                look: page.look
                corner: page.look.adw || page.look.ink ? 14 : 0
                facet: 4
                fill: page.look.alpha(page.look.text, next.hovered ? 0.10 : 0)
                Behavior on fill { ColorAnimation { duration: page.look.hoverMs } }
            }
            Poly {
                anchors.centerIn: parent
                width: 18
                height: 18
                d: "M7 4 L12 9 L7 14"
                stroke: page.look.text
                line: 1.6
            }
        }
    }

    // two switches side by side
    component Switch: Card {
        id: option
        property string title
        property string note
        property string name
        property bool checked
        signal flipped(bool value)

        width: (cards.width - 17) / 2
        height: 76
        look: page.look

        Column {
            x: 24
            width: flip.x - 40
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Label { look: page.look; text: option.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: 15 }
            Label {
                look: page.look
                text: option.note
                width: parent.width
                elide: Text.ElideRight
                color: page.look.muted
                font.pixelSize: 12
            }
        }
        Toggle {
            id: flip
            objectName: option.name
            anchors.right: parent.right
            anchors.rightMargin: 23
            anchors.verticalCenter: parent.verticalCenter
            look: page.look
            checked: option.checked
            onToggled: value => option.flipped(value)
        }
    }

    Row {
        id: colours
        y: carousel.y + carousel.height + 12
        spacing: 17
        Switch {
            name: "use-colors"
            title: page.look.t("Use this style's colours")
            note: page.look.t("The colour scheme follows the style.")
            checked: page.panel.useStyleColors
            onFlipped: value => page.panel.setUseStyleColors(value)
        }
        Switch {
            name: "dark-terminal"
            title: page.look.t("Keep the terminal dark")
            note: page.look.t("Kitty stays dark in any scheme.")
            checked: page.panel.darkTerminal
            onFlipped: value => page.panel.setDarkTerminal(value)
        }
    }

    PushButton {
        id: wallpaper
        objectName: "wallpaper-colors"
        anchors.right: parent.right
        y: 46
        width: 314
        look: page.look
        text: page.look.t("Back to the wallpaper colours")
        armed: !page.panel.themeBusy
        onAct: page.panel.restoreWallpaperColors()
    }

    Heading {
        id: heading
        y: colours.y + colours.height + 25
        look: page.look
        text: page.look.t("In this style")
    }

    Card {
        id: summary
        y: heading.y + heading.height + 11
        width: parent.width
        height: 152
        look: page.look

        Column {
            width: parent.width
            y: 1

            Repeater {
                model: [
                    { page: "launcher", name: page.look.t("Launcher"),
                        text: Summary.launcher(page.panel.launcher, page.words) },
                    { page: "dock", name: page.look.t("Dock"), text: Summary.dock(page.panel.dock, page.words) },
                    { page: "barra", name: page.look.t("Top bar"), text: Summary.bar(page.panel.bar,
                        page.panel.workspaceModel(page.panel.styleId, page.panel.bar.workspaces), page.words) },
                    { page: "notificacoes", name: page.look.t("Notifications"), text: page.look.t("Style card") }
                ]

                Item {
                    id: line
                    required property var modelData
                    required property int index

                    width: summary.width
                    height: 38

                    Label { x: 24; anchors.verticalCenter: parent.verticalCenter; look: page.look; text: line.modelData.name }
                    Label {
                        objectName: "summary-" + line.modelData.page
                        x: 176
                        width: link.x - x - 16
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        look: page.look
                        text: line.modelData.text
                        color: page.look.muted
                        font.pixelSize: 13
                    }
                    Pressable {
                        id: link
                        objectName: "adjust-" + line.modelData.page
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        width: word.implicitWidth + 8
                        height: 28
                        look: page.look
                        ringRadius: 4
                        ringCut: 0
                        onAct: page.panel.page = line.modelData.page
                        Meta {
                            id: word
                            anchors.centerIn: parent
                            look: page.look
                            text: page.look.t("Adjust →")
                            color: link.hovered ? page.look.text : page.look.accentText
                        }
                    }
                    Divider {
                        visible: line.index < 3
                        anchors.bottom: parent.bottom
                        x: 36
                        width: parent.width - 72
                        look: page.look
                    }
                }
            }
        }
    }
}
