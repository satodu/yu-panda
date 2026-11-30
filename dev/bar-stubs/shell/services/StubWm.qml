pragma Singleton
import QtQuick
import Quickshell

// A stand-in for Ryoku's Wm: the design's five workspaces and two windows. Every
// action is only a log line.
Singleton {
    id: root

    property var caps: ({ windowFloat: true, windowGeometry: true, workspaces: true })
    property var workspaces: [1, 2, 3, 4, 5].map(n => ({
        id: String(n), name: String(n), index: n, active: n === 2, occupied: n === 1 || n === 2 || n === 4,
        urgent: false, special: false, output: "TEST-1"
    }))
    property QtObject handle: QtObject {
        property bool fullscreen: false
        onFullscreenChanged: Act.note("act fullscreen", fullscreen)
    }
    property var windows: [
        { id: "w1", appId: "figcraft", title: "app-launcher - FigCraft", workspace: "2", output: "TEST-1",
          focusOrder: 0, floating: false, x: 12, y: 60, width: 1220, height: 1000, toplevel: root.handle },
        { id: "w2", appId: "ghostty", title: "Ghostty", workspace: "2", output: "TEST-1",
          focusOrder: 1, floating: false, x: 1252, y: 60, width: 656, height: 1000, toplevel: null }
    ]
    property var focusedWindow: root.windows[0]
    property bool covered: false
    function outputHasFullscreen(name) { return root.covered; }

    function focusWorkspace(id) {
        Act.note("act focusWorkspace", id);
        root.workspaces = root.workspaces.map(w => Object.assign({}, w, { active: w.id === String(id) }));
    }
    function focusWindow(id) { Act.note("act focusWindow", id); }
    function floatWindow(id) { Act.note("act floatWindow", id); }
    function moveWindowToWorkspace(id, ws) { Act.note("act moveWindow", id, ws); }
    function closeWindow(id) { Act.note("act closeWindow", id); }
}
