import QtQuick
import QtTest
import Quickshell
import shell.services
import "menu"

// Driven by dev/sidebar-e2e.sh: the design opened and closed like the host does.
ShellRoot {
    id: shell
    property int failures: 0
    property int closes: 0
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
    TestCase { id: input; name: "e2e"; when: false }

    FloatingWindow {
        implicitWidth: 500
        implicitHeight: 800
        Rectangle {
            id: canvas
            width: 500
            height: 800
            color: "transparent"
            Sidebar {
                id: menu
                screen: ({ name: "TEST-1", x: 0, y: 0, width: 1920, height: 1080 })
                availableWidth: 1900
                availableHeight: 1040
                width: implicitWidth
                height: implicitHeight
                onCloseRequested: {
                    shell.closes++;
                    menu.active = false;
                }
            }
        }
    }
    Timer {
        interval: 900; running: true
        onTriggered: {
            shell.check("closed, it asks no monitor", Devices.owners.length === 0);
            menu.active = true;
            second.start();
        }
    }
    Timer {
        id: second
        interval: 1200
        onTriggered: {
            shell.check("it shows the menu", shell.find(menu, "panel-menu") !== null);
            shell.check("it asks for its size", menu.implicitWidth === 460 && menu.implicitHeight > 400);
            shell.check("it reads the monitors while open", Devices.owners.length > 0
                && shell.find(menu, "light-3") !== null);
            canvas.grabToImage(result => {
                result.saveToFile(Quickshell.env("YU_OUT") + "/" + Quickshell.env("YU_STYLE") + "-menu.png");
                const tile = shell.find(menu, "tile-capture");
                input.mouseClick(tile, tile.width / 2, tile.height / 2);
                third.start();
            });
        }
    }
    Timer {
        id: third
        interval: 900
        onTriggered: {
            shell.check("capture asks the host to close, then opens Ryoku's tool", shell.closes === 1
                && Act.entries.indexOf("act spawn ryoku-cmd-ryoshot") >= 0);
            menu.active = true;
            fourth.start();
        }
    }
    Timer {
        id: fourth
        interval: 900
        onTriggered: {
            shell.check("it opens again", shell.find(menu, "panel-menu") !== null);
            menu.active = false;
            last.start();
        }
    }
    Timer {
        id: last
        interval: 5200
        onTriggered: {
            shell.check("closed, the monitors are let go", Devices.owners.length === 0);
            console.log("E2E done", shell.failures);
            Qt.quit();
        }
    }
}
