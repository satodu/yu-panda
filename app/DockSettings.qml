import QtQuick
import Quickshell
import Quickshell.Io

// The Yu Dock settings: ~/.config/yu-panda/dock.json
// {"floating": false, "media": false, "decor": true}. The dock watches this file
// and follows it live. A missing file, missing key or bad JSON give those
// defaults.
Item {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/yu-panda"
    readonly property string path: root.dir + "/dock.json"
    // What the file says. They change only once a write has reached the disk, so
    // a failed write leaves the switches where they were.
    property bool floating: false
    property bool media: false
    property bool decor: true
    // Changes waiting for the folder.
    property var pending: ({})

    signal saveError()

    function set(key, value) {
        const next = Object.assign({}, root.pending);
        next[key] = value;
        root.pending = next;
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

    function show(data) {
        root.floating = data.floating === true;
        root.media = data.media === true;
        root.decor = data.decor !== false;
    }

    // Keys not being changed are kept, known or not. Each write has a fresh
    // writer: a FileView skips text equal to its last one, even if that write
    // failed. The write blocks, so the next one reads this result.
    function write() {
        const data = Object.assign(root.parsed(), root.pending);
        root.pending = {};
        const job = writer.createObject(root, { values: data });
        job.setText(JSON.stringify(data, null, 4) + "\n");
    }

    Component {
        id: writer
        FileView {
            id: job
            property var values
            path: root.path
            preload: false
            blockWrites: true
            printErrors: false
            // Read the file again: a save replaces it, and the reader has to
            // keep watching the new one.
            onSaved: {
                root.show(job.values);
                file.reload();
                job.destroy();
            }
            onSaveFailed: {
                root.saveError();
                file.reload();
                job.destroy();
            }
        }
    }

    // FileView does not create the folder. Make it, then write or (re)read.
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.dir]
        onExited: exitCode => {
            if (Object.keys(root.pending).length === 0) {
                file.reload();
            } else if (exitCode === 0) {
                root.write();
            } else {
                root.pending = {};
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
        onLoaded: root.show(root.parsed())
        onLoadFailed: root.show({})
    }

    Component.onCompleted: mkdir.running = true
}
