import QtQuick
import Quickshell
import Quickshell.Io

// The Yu Dock setting: ~/.config/yu-panda/dock.json {"floating": false}. The
// dock watches this file and follows it live. A missing file, missing key or bad
// JSON mean false.
Item {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/yu-panda"
    readonly property string path: root.dir + "/dock.json"
    // What the file says. It changes only once a write has reached the disk, so
    // a failed write leaves the switch where it was.
    property bool floating: false
    // The value waiting for the folder, and the writer at work.
    property var pending: null
    property var job: null

    signal saveError()

    function setFloating(value) {
        root.pending = value;
        // Make the folder again each time: it may have been removed.
        if (!mkdir.running)
            mkdir.running = true;
    }

    function parsed() {
        try {
            const data = JSON.parse(file.text());
            return data !== null && typeof data === "object" && !Array.isArray(data) ? data : {};
        } catch (e) {
            return {};
        }
    }

    // Keys this program does not know are kept. Each write has a fresh writer:
    // a FileView skips text equal to its last one, even if that write failed.
    function write() {
        const data = root.parsed();
        data.floating = root.pending;
        root.pending = null;
        if (root.job)
            root.job.destroy();
        root.job = writer.createObject(root, { value: data.floating });
        root.job.setText(JSON.stringify(data, null, 4) + "\n");
    }

    // The write is over. Read the file again: a save replaces it, and the
    // reader has to keep watching the new one.
    function settled() {
        root.job.destroy();
        root.job = null;
        file.reload();
    }

    Component {
        id: writer
        FileView {
            property bool value
            path: root.path
            preload: false
            printErrors: false
            onSaved: {
                root.floating = value;
                root.settled();
            }
            onSaveFailed: {
                root.saveError();
                root.settled();
            }
        }
    }

    // FileView does not create the folder. Make it, then write or (re)read.
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: exitCode => {
            if (root.pending === null) {
                file.reload();
            } else if (exitCode === 0) {
                root.write();
            } else {
                root.pending = null;
                root.saveError();
            }
        }
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        watchChanges: true
        printErrors: false
        // The folder may be gone too, and its watch with it: make it again,
        // which reloads once it exists.
        onFileChanged: {
            reload();
            mkdir.running = true;
        }
        onLoaded: root.floating = root.parsed().floating === true
        onLoadFailed: root.floating = false
    }

    Component.onCompleted: mkdir.running = true
}
