import QtQuick
import Quickshell
import Quickshell.Io

// The dock's own setting: ~/.config/yu-panda/dock.json {"floating": false}.
// Read live. A missing folder or file, bad JSON or any other value mean false.
// The dock only reads it; the Yu Panda app writes it.
Item {
    id: prefs

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/yu-panda"
    property bool floating: false

    function read() {
        let value = false;
        try {
            value = JSON.parse(file.text()).floating === true;
        } catch (e) {
            value = false;
        }
        prefs.floating = value;
    }

    // A file cannot be watched inside a folder that does not exist. Make it,
    // then (re)read the file.
    Process {
        id: mkdir
        command: ["mkdir", "-p", prefs.dir]
        onExited: file.reload()
    }

    FileView {
        id: file
        path: prefs.dir + "/dock.json"
        // the first read is immediate, so a floating dock never starts flush
        blockLoading: true
        watchChanges: true
        printErrors: false
        // The folder may be gone too, and its watch with it: make it again,
        // which reloads once it exists.
        onFileChanged: {
            reload();
            mkdir.running = true;
        }
        onLoaded: prefs.read()
        onLoadFailed: prefs.floating = false
    }

    Component.onCompleted: mkdir.running = true
}
