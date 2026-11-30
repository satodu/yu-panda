import QtQuick
import Quickshell
import Quickshell.Io
import "osd"

// Driven by dev/osd-e2e.sh: one design per kind, fed like the shell's host.
ShellRoot {
    id: shell
    property int failures: 0
    property var steps: []
    property int at: 0
    function check(name, ok) {
        console.log("E2E", ok ? "ok  " : "FAIL", name);
        if (!ok)
            shell.failures++;
    }
    function find(item, name) {
        if (item.objectName === name && item.visible)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const found = shell.find(item.children[i], name);
            if (found)
                return found;
        }
        return null;
    }
    function shot(name, then) {
        canvas.grabToImage(result => {
            result.saveToFile(Quickshell.env("YU_OUT") + "/" + Quickshell.env("YU_STYLE") + "-" + name + ".png");
            then();
        });
    }
    FileView { id: writer; blockWrites: true; printErrors: false }

    FloatingWindow {
        implicitWidth: 960
        implicitHeight: 520
        Rectangle {
            id: canvas
            width: 960
            height: 520
            color: "transparent"
            Column {
                x: 10; y: 10; spacing: 4
                Osd { id: volume; kind: "volume"; screen: null; value: 0.4; maxValue: 1.5; width: implicitWidth; height: implicitHeight }
                Osd { id: light; kind: "brightness"; screen: null; value: 0.8; width: implicitWidth; height: implicitHeight }
                Osd { id: mic; kind: "mic"; screen: null; value: 0.5; muted: true; width: implicitWidth; height: implicitHeight }
                Osd { id: keys; kind: "keyboard"; screen: null; label: "Português"; width: implicitWidth; height: implicitHeight }
            }
        }
    }

    function all() { return [volume, light, mic, keys]; }

    Timer {
        interval: 1200
        running: true
        onTriggered: {
            shell.check("starts hidden", volume.reveal === 0 && volume.placement === "bottom");
            shell.check("asks for its own size", volume.implicitWidth === 448 && volume.implicitHeight === 96);
            shell.all().forEach(o => o.shown = true);
            second.start();
        }
    }
    Timer {
        id: second
        interval: 900
        onTriggered: {
            shell.check("arrives", volume.reveal === 1);
            shell.check("says the level", shell.find(volume, "osdNumber").text === "40%");
            shell.check("says muted", shell.find(mic, "osdNumber").text === "Muted");
            shell.check("the keyboard has words and no level", shell.find(keys, "osdLevel") === null
                && shell.find(keys, "osdLayout").text.toLowerCase() === "português");
            volume.value = 1.24;
            third.start();
        }
    }
    Timer {
        id: third
        interval: 900
        onTriggered: {
            shell.check("goes past 100% when boosted", shell.find(volume, "osdNumber").text === "124%"
                && volume.boosted && Math.abs(volume.level - 1.24) < 0.001);
            shell.shot("lying", () => {
                writer.path = Quickshell.env("XDG_CONFIG_HOME") + "/yu-panda/osd.json";
                writer.setText(JSON.stringify({ position: "side" }));
                fourth.start();
            });
        }
    }
    Timer {
        id: fourth
        interval: 1200
        onTriggered: {
            shell.check("stands at the side when asked", volume.placement === "right" && volume.implicitHeight === 328
                && volume.implicitWidth === 96);
            shell.check("the keyboard stays lying", keys.placement === "bottom");
            standing.visible = true;
            fifth.start();
        }
    }
    FloatingWindow {
        implicitWidth: 400
        implicitHeight: 360
        Rectangle {
            id: standing
            width: 400
            height: 360
            color: "transparent"
        }
    }
    Timer {
        id: fifth
        interval: 600
        onTriggered: {
            [volume, light].forEach((o, i) => { o.parent = standing; o.x = 20 + 130 * i; o.y = 10; });
            sixth.start();
        }
    }
    Timer {
        id: sixth
        interval: 600
        onTriggered: standing.grabToImage(result => {
            result.saveToFile(Quickshell.env("YU_OUT") + "/" + Quickshell.env("YU_STYLE") + "-standing.png");
            volume.shown = false;
            last.start();
        })
    }
    Timer {
        id: last
        interval: 900
        onTriggered: {
            shell.check("leaves", volume.reveal === 0);
            console.log("E2E done", shell.failures);
            Qt.quit();
        }
    }
}
