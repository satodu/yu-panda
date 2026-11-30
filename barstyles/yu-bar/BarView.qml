import QtQuick
import "items"
import "parts"

// The bar itself, in one strip or as islands.
Item {
    id: root

    property var look
    property var backend
    property var desk
    property var options

    readonly property bool islands: root.options.format === "islands"
    // the full bar's height; islands are a little shorter and float
    property int barHeight: 48
    readonly property int band: root.islands ? root.barHeight - root.look.px(4) : root.barHeight
    readonly property int lift: root.islands ? root.look.px(8) : 0
    // the screen space the bar keeps for itself
    readonly property int reserve: root.islands ? root.barHeight + root.look.px(4) : root.barHeight
    readonly property alias leftCluster: leftSide
    readonly property alias centerCluster: middle
    readonly property alias mediaCluster: mediaSide
    readonly property alias statusCluster: statusSide

    implicitHeight: root.lift + root.band + (root.islands ? root.look.px(5) : 0)

    Rectangle {
        visible: !root.islands
        width: parent.width
        height: root.band
        color: root.look.surface
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: root.look.line
        }
        // clicks on the empty strip stay on the bar
        MouseArea { anchors.fill: parent }
    }

    // asked for as long as the option is on: the item itself only exists once
    // there is a paired device to show
    Claim {
        backend: root.backend
        topic: "phone"
        wanted: root.visible && root.options.phone
    }

    Cluster {
        id: leftSide
        look: root.look
        island: root.islands
        x: root.look.px(root.islands ? 16 : 8)
        y: root.lift
        height: root.band

        LauncherItem {
            id: launcherItem
            visible: root.options.launcherButton
            look: root.look; backend: root.backend; desk: root.desk
        }
        Separator {
            visible: root.options.launcherButton && root.options.showWorkspaces
            look: root.look
        }
        WorkspaceRow {
            visible: root.options.showWorkspaces
            look: root.look; backend: root.backend; desk: root.desk
            model: root.options.workspaces
        }
        Separator {
            visible: windowTitle.visible
                && (root.options.launcherButton || root.options.showWorkspaces)
            look: root.look
        }
        WindowTitle {
            id: windowTitle
            look: root.look; backend: root.backend; desk: root.desk
            visible: !root.islands && root.options.windowTitle && root.backend.activeWindow !== null
            maxWidth: Math.max(0, middle.x - leftSide.x - windowTitle.x - 40)
        }
    }

    Cluster {
        id: middle
        look: root.look
        island: root.islands
        x: Math.round((root.width - width) / 2)
        y: root.lift
        height: root.band

        ClockItem {
            visible: root.options.clock
            date: root.options.date
            look: root.look; backend: root.backend; desk: root.desk
            weather: root.options.weather
            ruler: !root.islands
        }
    }

    Cluster {
        id: mediaSide
        look: root.look
        island: root.islands
        x: statusSide.x - width - (root.islands ? root.look.px(16) : 0)
        y: root.lift
        height: root.band

        MediaItem {
            // the title gives way before the music reaches the clock
            titleWidth: Math.max(root.look.px(60), Math.min(root.look.px(144),
                statusSide.x - middle.x - middle.width - root.look.px(root.islands ? 140 : 124)))
            look: root.look; backend: root.backend; desk: root.desk
            visible: root.options.media && root.backend.mediaPresent
        }
        Separator {
            visible: !root.islands && root.options.media && root.backend.mediaPresent
            look: root.look
        }
    }

    Cluster {
        id: statusSide
        look: root.look
        island: root.islands
        x: root.width - width - (root.islands ? root.look.px(16) : 1)
        y: root.lift
        height: root.band

        StatsItem {
            visible: root.options.stats
            look: root.look; backend: root.backend; desk: root.desk
        }
        Separator {
            visible: root.options.stats && (root.options.phone || root.options.bluetooth || root.options.network
                || root.options.volume || root.options.notifications || root.options.power
                || root.options.settingsButton)
            look: root.look
        }
        StatusItem {
            readonly property var device: root.backend.phoneDevice
            readonly property bool near: device !== null && device.reachable
            objectName: "phone"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "phone"
            visible: root.options.phone && (device !== null || root.backend.phoneRequest !== null)
            icon: near ? "phone" : "phoneOff"
            tone: near ? root.look.text : root.look.muted
            value: near && device.charge >= 0 ? device.charge + "%" : ""
            badge: root.backend.phoneRequest !== null || (near && root.backend.phone.notifications.length > 0)
        }
        StatusItem {
            objectName: "bluetooth"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "bluetooth"
            visible: root.options.bluetooth && root.backend.bluetoothAvailable
            icon: "bluetooth"
            tone: root.backend.bluetoothEnabled ? root.look.text : root.look.muted
        }
        StatusItem {
            objectName: "network"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "network"
            visible: root.options.network
            icon: root.backend.networkKind === "ethernet" ? "ethernet"
                : root.backend.networkKind === "wifi" ? "wifi" : "wifiOff"
            tone: root.backend.networkKind ? root.look.text : root.look.muted
        }
        StatusItem {
            objectName: "volume"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "sound"
            visible: root.options.volume && root.backend.hasOutput
            icon: root.backend.muted ? "speakerOff" : "speaker"
            value: Math.round(root.backend.volume * 100)
            onWheeled: direction => root.backend.setVolume(root.backend.volume + direction * 0.05)
        }
        StatusItem {
            objectName: "notifications"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "notifications"
            visible: root.options.notifications
            icon: root.backend.dnd ? "bellOff" : "bell"
            badge: root.backend.notifications.length > 0
        }
        StatusItem {
            objectName: "settings"
            look: root.look; backend: root.backend; desk: root.desk
            visible: root.options.settingsButton && root.backend.hasSettings
            icon: "settings"
            acts: true
            onActivated: {
                root.desk.controller.close();
                root.backend.openSettings();
            }
        }
        StatusItem {
            objectName: "power"
            look: root.look; backend: root.backend; desk: root.desk
            panel: "power"
            visible: root.options.power
            icon: "power"
            tone: root.look.brutal ? root.look.accentText : root.look.text
        }
    }
}
