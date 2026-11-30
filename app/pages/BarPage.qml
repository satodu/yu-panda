import QtQuick
import "../parts"
import "../styles/prefs.js" as Store

// Top bar: this style's format, workspace model and what the bar shows.
Item {
    id: page

    property var look
    property var panel

    readonly property var value: page.panel.bar

    implicitHeight: options.y + options.height + 24

    function set(key, value) { page.panel.setBar(key, value); }

    PageHeader {
        width: parent.width
        look: page.look
        title: page.look.t("Top bar")
        subtitle: page.look.t("These options apply only to the %1 style.", [page.look.style.name])
        resettable: true
        onReset: page.panel.resetBar()
    }

    // ── format ──────────────────────────────────────────────────────────
    Heading { y: 157; look: page.look; text: page.look.t("Format") }

    Row {
        y: 188
        spacing: 16
        Repeater {
            model: [
                { key: "full", label: page.look.t("Full bar") },
                { key: "islands", label: page.look.t("Islands") }
            ]
            ChoiceCard {
                id: format
                required property var modelData
                objectName: "format-" + modelData.key
                width: (page.width - 16) / 2
                height: 105
                screenHeight: 50
                screenMargin: 20
                look: page.look
                text: modelData.label
                chosen: page.value.format === modelData.key
                onAct: page.set("format", format.modelData.key)

                FormatDrawing {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 4
                    look: page.look
                    format: format.modelData.key
                }
            }
        }
    }

    // ── height: on the format's title line, so the page stays one screen ──
    Heading {
        anchors.right: heights.left
        anchors.rightMargin: 14
        y: 157
        look: page.look
        text: page.look.t("Height")
    }
    Choice {
        id: heights
        anchors.right: parent.right
        y: 150
        width: 446
        spacing: 4
        buttonHeight: 32
        look: page.look
        prefix: "height-"
        options: Store.BAR_HEIGHTS.map(n => ({ key: String(n), label: String(n) }))
        current: String(page.value.height)
        onChose: key => page.set("height", Number(key))
    }

    // ── workspaces ──────────────────────────────────────────────────────
    Heading { y: 313; look: page.look; text: page.look.t("Workspace model") }

    Row {
        y: 344
        spacing: 16
        Repeater {
            model: ["a", "b", "c"]
            ChoiceCard {
                id: model
                required property string modelData
                objectName: "workspaces-" + modelData
                width: (page.width - 32) / 3
                height: 128
                look: page.look
                text: page.panel.workspaceModel(page.panel.styleId, modelData)
                chosen: page.value.workspaces === modelData
                onAct: page.set("workspaces", model.modelData)

                WorkspaceDrawing {
                    anchors.fill: parent
                    look: page.look
                    model: model.modelData
                }
            }
        }
    }

    // ── what to show ────────────────────────────────────────────────────
    Heading { y: 497; look: page.look; text: page.look.t("What to show") }

    Card {
        id: options
        y: 528
        width: parent.width
        height: grid.height + 8
        look: page.look

        Grid {
            id: grid
            y: 4
            width: parent.width
            columns: 3
            Repeater {
                model: [
                    { key: "launcherButton", title: page.look.t("Launcher button"), hint: page.look.t("Opens the launcher from the bar") },
                    { key: "showWorkspaces", title: page.look.t("Workspaces"), hint: page.look.t("The numbers or marks") },
                    { key: "windowTitle", title: page.look.t("Active window title"), hint: page.look.t("Only on the full bar") },
                    { key: "clock", title: page.look.t("Clock"), hint: page.look.t("Opens the calendar") },
                    { key: "date", title: page.look.t("Date"), hint: page.look.t("Beside the time") },
                    { key: "weather", title: page.look.t("Weather"), hint: page.look.t("Next to the clock") },
                    { key: "media", title: page.look.t("Music playing"), hint: page.look.t("Cover, title and pause") },
                    { key: "stats", title: page.look.t("CPU and memory"), hint: page.look.t("Live usage") },
                    { key: "phone", title: page.look.t("Phone"), hint: page.look.t("KDE Connect: battery and alerts") },
                    { key: "bluetooth", title: page.look.t("Bluetooth"), hint: page.look.t("Devices and battery") },
                    { key: "network", title: page.look.t("Network"), hint: page.look.t("Wi-Fi or cable") },
                    { key: "volume", title: page.look.t("Volume"), hint: page.look.t("The wheel changes it") },
                    { key: "notifications", title: page.look.t("Notifications"), hint: page.look.t("List and do not disturb") },
                    { key: "settingsButton", title: page.look.t("Settings button"), hint: page.look.t("Opens Yu Settings from the bar") },
                    { key: "power", title: page.look.t("Power button"), hint: page.look.t("Lock, restart, shut down") }
                ]
                OptionRow {
                    required property var modelData
                    required property int index
                    width: Math.floor(grid.width / 3)
                    height: 48
                    margin: 16
                    look: page.look
                    title: modelData.title
                    hint: modelData.hint
                    divided: index < 12
                    checked: page.value[modelData.key] === true
                    control.objectName: "bar-" + modelData.key
                    onToggled: value => page.set(modelData.key, value)
                }
            }
        }
    }
}
