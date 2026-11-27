import QtQuick
import Quickshell
import Quickshell.Io

// The dock's own settings: ~/.config/yu-panda/dock.json
// {"floating": false, "media": false}. Read live. A missing folder or file, bad
// JSON or any value other than true mean false. The dock only reads it; the Yu
// Panda app writes it.
Item {
    id: prefs

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/yu-panda"
    property bool floating: false
    // show the now-playing block while something plays
    property bool media: false

    function read() {
        let data = null;
        try {
            data = JSON.parse(file.text());
        } catch (e) {
            data = null;
        }
        prefs.floating = data?.floating === true;
        prefs.media = data?.media === true;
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
        onLoadFailed: {
            prefs.floating = false;
            prefs.media = false;
        }
    }

    Component.onCompleted: mkdir.running = true
}
