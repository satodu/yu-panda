import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "shared"

// The power window: the slip in a layer-shell overlay on the named monitor. Main
// makes it while the controller is open or closing; it only reads the controller
// and hands it steps, runs and dismissals.
PanelWindow {
    id: win

    required property var controller

    Look { id: look }

    // born closed, so the first open plays its arrival
    property bool ready: false
    readonly property bool up: win.ready && win.controller.open
    readonly property real s: Tokens.uiScaleFor(win.controller.drawMon)
    property real reveal: win.up ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: win.up ? look.enterMs : look.exitMs
            easing.type: look.ease
        }
    }

    screen: {
        const list = Quickshell.screens;
        for (let i = 0; i < list.length; i++)
            if (list[i] && list[i].name === win.controller.drawMon)
                return list[i];
        return list.length > 0 ? list[0] : null;
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ryoku-power"
    WlrLayershell.keyboardFocus: win.up ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Component.onCompleted: Qt.callLater(function () { win.ready = true; })

    Slip {
        anchors.fill: parent
        look: look
        actions: win.controller.actions
        selected: win.controller.selected
        s: win.s
        reveal: win.reveal
        live: win.up
        onDismiss: win.controller.hide()
        onStep: d => win.controller.step(d)
        onRun: index => win.controller.run(index)
        onHover: index => win.controller.selected = index
    }
}
