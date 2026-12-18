import QtQuick
import QtQuick.Layouts
import Ryoku.Ui.Singletons
import shell.services as Ryoku
import "shared/parts"

// One screen of clipboard: dim backdrop and a centred panel with the search,
// the history and a preview of the chosen entry. It draws; Main.qml owns the
// window. Every colour, radius and motion comes from `look`, so the active
// yu-panda style decides how it looks and how it moves.
//   brutal  hard 2 px frame, accent bar on the chosen row, cuts in
//   galdr   chamfered plate that slides in from the left
//   ink     soft plate that rises out of a fade
//   adwaita rounded popover with pill search and soft row washes
Item {
    id: root

    property var look
    property bool open: false

    signal dismiss()

    property string query: ""
    property bool armed: false
    readonly property var entries: root.filtered(Ryoku.Clipboard.entries, root.query)
    readonly property var current: list.currentIndex >= 0 && list.currentIndex < root.entries.length
        ? root.entries[list.currentIndex] : null

    // ── what an entry is called ─────────────────────────────────────────
    function sizeText(e) {
        return e.w && e.h ? e.w + "×" + e.h : "";
    }
    function textOf(e) {
        if (e.kind === "image")
            return root.look.tr("Picture") + " " + root.sizeText(e);
        if (e.kind === "binary")
            return e.mime || root.look.tr("Other");
        return String(e.preview || "");
    }
    function filtered(source, q) {
        const needle = String(q).toLowerCase();
        const out = [];
        const all = source || [];
        for (let i = 0; i < all.length; i++) {
            const e = all[i];
            if (!e || e.id === undefined)
                continue;
            if (needle.length > 0 && root.textOf(e).toLowerCase().indexOf(needle) < 0)
                continue;
            out.push(e);
        }
        return out;
    }
    function ago(ms) {
        const s = Math.max(0, (Date.now() - Number(ms || 0)) / 1000);
        if (s < 60)
            return root.look.tr("now");
        if (s < 3600)
            return root.look.tr("%1 min", [Math.floor(s / 60)]);
        if (s < 86400)
            return root.look.tr("%1 h", [Math.floor(s / 3600)]);
        return root.look.tr("%1 d", [Math.floor(s / 86400)]);
    }

    // ── what it does with one ───────────────────────────────────────────
    function copyCurrent() {
        if (!root.current)
            return;
        Ryoku.Clipboard.copy(Number(root.current.id));
        root.dismiss();
    }
    function deleteCurrent() {
        if (!root.current)
            return;
        // a starred entry is protected: drop the star first
        if (root.current.starred)
            Ryoku.Clipboard.star(Number(root.current.id), false);
        Ryoku.Clipboard.del(Number(root.current.id));
    }
    function starCurrent() {
        if (root.current)
            Ryoku.Clipboard.star(Number(root.current.id), root.current.starred !== true);
    }
    function clearAll() {
        if (!root.armed) {
            root.armed = true;
            disarm.restart();
            return;
        }
        root.armed = false;
        Ryoku.Clipboard.clear();
    }
    function move(by) {
        if (root.entries.length > 0)
            list.currentIndex = Math.max(0, Math.min(root.entries.length - 1, list.currentIndex + by));
    }
    function key(ev) {
        const ctrl = (ev.modifiers & Qt.ControlModifier) !== 0;
        if (ev.key === Qt.Key_Escape)
            root.dismiss();
        else if (ev.key === Qt.Key_Down || (ctrl && ev.key === Qt.Key_N))
            root.move(1);
        else if (ev.key === Qt.Key_Up || (ctrl && ev.key === Qt.Key_P))
            root.move(-1);
        else if (ev.key === Qt.Key_PageDown)
            root.move(6);
        else if (ev.key === Qt.Key_PageUp)
            root.move(-6);
        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter)
            root.copyCurrent();
        else if (ctrl && ev.key === Qt.Key_D)
            root.deleteCurrent();
        else if (ctrl && ev.key === Qt.Key_S)
            root.starCurrent();
        else
            return;
        ev.accepted = true;
    }

    Timer {
        id: disarm
        interval: 3000
        onTriggered: root.armed = false
    }

    // keeps the chosen row on an entry that is still there
    onEntriesChanged: {
        if (list.currentIndex >= root.entries.length)
            list.currentIndex = Math.max(0, root.entries.length - 1);
    }

    // ── coming and going, at the style's pace ───────────────────────────
    property real reveal: 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.open ? root.look.enterMs : root.look.exitMs
            easing.type: root.look.ease
        }
    }
    onOpenChanged: {
        root.reveal = root.open ? 1 : 0;
        if (root.open) {
            field.text = "";
            list.currentIndex = 0;
            field.forceActiveFocus();
            Ryoku.Clipboard.wake();
        }
    }
    Component.onCompleted: {
        root.reveal = root.open ? 1 : 0;
        field.forceActiveFocus();
        Ryoku.Clipboard.wake();
    }
    Component.onDestruction: Ryoku.Clipboard.wake()

    Rectangle {
        anchors.fill: parent
        color: root.look.alpha(Qt.darker(root.look.surface, 1.8), 0.6)
        opacity: Math.min(1, root.reveal * 2)
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    // a small button on the panel
    component Chip: Item {
        id: chip
        property string label: ""
        property bool strong: false
        signal clicked()
        implicitWidth: chipText.implicitWidth + root.look.px(26)
        implicitHeight: root.look.px(30)
        Plate {
            anchors.fill: parent
            radius: root.look.adw ? height / 2 : root.look.radius
            chamfer: root.look.galdr ? root.look.chamfer : 0
            fill: chipArea.pressed ? root.look.pressFill
                : chip.strong ? root.look.accent
                : chipArea.containsMouse ? root.look.hoverFill : root.look.alpha(root.look.text, 0.06)
            Behavior on fill { ColorAnimation { duration: root.look.hoverMs } }
        }
        Text {
            id: chipText
            anchors.centerIn: parent
            text: root.look.caps(chip.label)
            color: chip.strong && !chipArea.pressed ? root.look.accentInk : root.look.text
            font.family: root.look.family
            font.pixelSize: root.look.type(12)
            font.weight: root.look.strongWeight
            font.letterSpacing: root.look.track
            textFormat: Text.PlainText
        }
        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    Item {
        id: card
        width: Math.min(root.width - 48, root.look.px(780))
        height: Math.min(root.height - 48, root.look.px(500))
        anchors.centerIn: parent
        opacity: root.look.brutal ? (root.reveal > 0.5 ? 1 : 0) : root.reveal
        scale: root.look.adw ? 0.96 + 0.04 * root.reveal : 1
        transform: Translate {
            x: root.look.galdr ? -24 * (1 - root.reveal) : 0
            y: root.look.ink ? 14 * (1 - root.reveal) : 0
        }

        // swallows clicks that land on the panel itself
        MouseArea { anchors.fill: parent }

        Rectangle {
            visible: root.look.adw || root.look.ink
            y: root.look.px(6)
            width: parent.width
            height: parent.height
            radius: root.look.panelRadius
            color: root.look.shade
        }
        Plate {
            anchors.fill: parent
            fill: root.look.surface
            radius: root.look.panelRadius
            chamfer: root.look.galdr ? root.look.chamfer * 2 : 0
            line: root.look.brutal ? 2 : root.look.galdr ? 1 : 0
            stroke: root.look.brutal ? root.look.accent : root.look.lineStrong
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: root.look.px(18)
            spacing: root.look.px(12)

            // ── header ──────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: root.look.px(12)
                Title {
                    look: root.look
                    text: root.look.caps(root.look.tr("Clipboard history"))
                    font.pixelSize: root.look.type(20)
                    font.letterSpacing: root.look.track
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Meta {
                    look: root.look
                    label: root.entries.length > 0 ? String(root.entries.length) : ""
                }
                Chip {
                    label: root.armed ? root.look.tr("Press again to clear") : root.look.tr("Clear history")
                    strong: root.armed
                    visible: Ryoku.Clipboard.entries.length > 0
                    onClicked: root.clearAll()
                }
            }

            // ── search ──────────────────────────────────────────────────
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.look.px(40)
                Plate {
                    anchors.fill: parent
                    radius: root.look.adw ? height / 2 : root.look.radius
                    chamfer: root.look.galdr ? root.look.chamfer : 0
                    fill: root.look.alpha(root.look.text, field.activeFocus ? 0.10 : 0.07)
                    line: root.look.brutal ? 1 : 0
                    stroke: root.look.lineStrong
                    Behavior on fill { ColorAnimation { duration: root.look.hoverMs } }
                }
                TextInput {
                    id: field
                    anchors.fill: parent
                    anchors.leftMargin: root.look.px(16)
                    anchors.rightMargin: root.look.px(16)
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: root.look.text
                    selectionColor: root.look.accent
                    selectedTextColor: root.look.accentInk
                    font.family: root.look.family
                    font.pixelSize: root.look.type(15)
                    font.weight: root.look.bodyWeight
                    onTextChanged: {
                        root.query = field.text;
                        list.currentIndex = 0;
                        root.armed = false;
                    }
                    Keys.onPressed: ev => root.key(ev)

                    Text {
                        visible: field.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.look.tr("Search history")
                        color: root.look.muted
                        font: field.font
                    }
                }
            }

            // ── history and preview ─────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.look.px(14)

                Item {
                    Layout.fillHeight: true
                    Layout.preferredWidth: parent.width * 0.46

                    ListView {
                        id: list
                        anchors.fill: parent
                        clip: true
                        model: root.entries
                        currentIndex: 0
                        spacing: root.look.px(2)
                        boundsBehavior: Flickable.StopAtBounds
                        highlightFollowsCurrentItem: false
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool selected: ListView.isCurrentItem
                            width: ListView.view.width
                            height: root.look.px(46)

                            Plate {
                                anchors.fill: parent
                                radius: root.look.radius
                                fill: row.selected ? root.look.selectedFill
                                    : rowHover.hovered ? root.look.hoverFill : "transparent"
                                Behavior on fill { ColorAnimation { duration: root.look.hoverMs } }
                            }
                            Rectangle {
                                visible: row.selected
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: parent.height - root.look.px(16)
                                color: root.look.selectedLine
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.look.px(12)
                                anchors.rightMargin: root.look.px(12)
                                spacing: root.look.px(10)

                                Image {
                                    visible: row.modelData.kind === "image" && String(row.modelData.thumb || "").length > 0
                                    Layout.preferredWidth: root.look.px(32)
                                    Layout.preferredHeight: root.look.px(32)
                                    source: visible ? "file://" + row.modelData.thumb : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize.width: 64
                                    sourceSize.height: 64
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Text {
                                        Layout.fillWidth: true
                                        text: root.textOf(row.modelData).split("\n")[0]
                                        color: row.selected ? root.look.selectedText : root.look.text
                                        font.family: root.look.family
                                        font.pixelSize: root.look.type(14)
                                        font.weight: row.selected ? root.look.strongWeight : root.look.bodyWeight
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        textFormat: Text.PlainText
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: root.ago(row.modelData.at)
                                        color: row.selected ? root.look.selectedText : root.look.muted
                                        opacity: row.selected ? 0.8 : 1
                                        font.family: root.look.family
                                        font.pixelSize: root.look.type(11)
                                        textFormat: Text.PlainText
                                    }
                                }
                                Text {
                                    visible: row.modelData.starred === true
                                    text: "★"
                                    color: row.selected ? root.look.selectedText : root.look.accentText
                                    font.pixelSize: root.look.type(14)
                                }
                            }

                            HoverHandler {
                                id: rowHover
                                cursorShape: Qt.PointingHandCursor
                                onHoveredChanged: if (hovered) list.currentIndex = row.index
                            }
                            TapHandler {
                                onTapped: {
                                    list.currentIndex = row.index;
                                    root.copyCurrent();
                                }
                            }
                        }
                    }

                    Text {
                        visible: root.entries.length === 0
                        anchors.centerIn: parent
                        text: root.query.length > 0 ? root.look.tr("No match") : root.look.tr("Nothing copied yet")
                        color: root.look.muted
                        font.family: root.look.family
                        font.pixelSize: root.look.type(14)
                        textFormat: Text.PlainText
                    }
                }

                // the chosen entry, whole
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Plate {
                        anchors.fill: parent
                        radius: root.look.radius
                        chamfer: root.look.galdr ? root.look.chamfer : 0
                        fill: root.look.raised
                    }
                    ColumnLayout {
                        visible: root.current !== null
                        anchors.fill: parent
                        anchors.margins: root.look.px(14)
                        spacing: root.look.px(10)

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            Text {
                                visible: root.current !== null && root.current.kind !== "image"
                                width: parent.width
                                text: root.current ? root.textOf(root.current) : ""
                                color: root.look.text
                                font.family: root.look.family
                                font.pixelSize: root.look.type(14)
                                font.weight: root.look.bodyWeight
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                            }
                            Image {
                                visible: root.current !== null && root.current.kind === "image"
                                anchors.fill: parent
                                source: visible && String(root.current.thumb || "").length > 0
                                    ? "file://" + root.current.thumb : ""
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }
                        }
                        Meta {
                            look: root.look
                            Layout.fillWidth: true
                            label: !root.current ? "" : (root.current.kind === "image" ? root.look.tr("Picture")
                                : root.current.kind === "binary" ? root.look.tr("Other") : root.look.tr("Text"))
                                + (root.sizeText(root.current) !== "" ? "  ·  " + root.sizeText(root.current) : "")
                                + "  ·  " + root.ago(root.current.at)
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: root.look.px(8)
                            Chip {
                                label: root.look.tr("Copy")
                                strong: true
                                onClicked: root.copyCurrent()
                            }
                            Chip {
                                label: root.current && root.current.starred ? root.look.tr("Unstar") : root.look.tr("Star")
                                onClicked: root.starCurrent()
                            }
                            Item { Layout.fillWidth: true }
                            Chip {
                                label: root.look.tr("Delete")
                                onClicked: root.deleteCurrent()
                            }
                        }
                    }
                }
            }

            // ── keys ────────────────────────────────────────────────────
            Meta {
                look: root.look
                Layout.fillWidth: true
                label: root.look.tr("↵ copy   Ctrl+S star   Ctrl+D delete   Esc close")
            }
        }
    }
}
