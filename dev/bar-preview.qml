pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Ryoku.Ui.Singletons
import "bar"
import "bar/styles"
import shell.services

// Driven by dev/bar-preview.sh: the real bar over the stand-in services of
// dev/bar-stubs/, grabbed to PNG files.
ShellRoot {
    id: shell

    readonly property string out: Quickshell.env("YU_OUT")
    readonly property string style: Quickshell.env("YU_STYLE")
    readonly property string scheme: Quickshell.env("YU_SCHEME") || ""
    readonly property var panels: ["clock", "media", "system", "sound", "bluetooth", "network",
        "notifications", "power", "launcher", "workspace", "window", "phone", "tray", "traymenu", "traytip", "menu", "brightness"]

    FileView { path: shell.scheme; id: palette; blockLoading: true; printErrors: false }

    FloatingWindow {
        implicitWidth: 1920
        implicitHeight: 1600

        Item {
            id: canvas
            width: 1920
            height: 2700

            Backend {
                id: data
                screen: ({ name: "TEST-1", x: 0, y: 0, width: 1920, height: 1080 })
                fixedNow: new Date(2026, 10, 27, 21, 40)
                topCommand: ["cat", Quickshell.env("YU_TOP")]
                routeCommand: ["echo", "[{\"dev\":\"eth0\",\"prefsrc\":\"192.168.0.12\"}]"]
            }
            Look { id: look; lang: Quickshell.env("YU_LANG") || "pt_BR" }
            Prefs { id: prefs }
            component Wall: Rectangle {
                gradient: Gradient {
                    GradientStop { position: 0; color: look.mix(look.surface, look.text, look.light ? 0.2 : 0.06) }
                    GradientStop { position: 1; color: look.mix(look.surface, look.text, look.light ? 0.12 : 0.015) }
                }
            }

            // the bar on its screen, cut to `height`
            Item {
                id: stage
                width: 1920
                height: 560
                clip: true
                Wall { anchors.fill: parent }
                Desk {
                    id: desk
                    width: 1920
                    height: 1080
                    backend: data
                    look: look
                    options: stage.options
                }
                property var options: prefs.value
            }

            Item {
                id: sheet
                width: 1920
                height: 2680
                visible: false
                Wall { anchors.fill: parent }
                Repeater {
                    id: cards
                    model: 0
                    delegate: PanelFrame {
                        required property int index
                        x: 60 + (index % 4) * 460
                        y: 40 + Math.floor(index / 4) * 505
                        look: look
                        backend: data
                        desk: desk
                        panel: shell.panels[index]
                    }
                }
            }

            // the wide and the held panels, at rest and in motion
            Item {
                id: show
                width: 1920
                height: 2680
                visible: false
                Wall { anchors.fill: parent }
                Repeater {
                    id: shows
                    model: []
                    delegate: PanelFrame {
                        required property var modelData
                        x: modelData.x
                        y: modelData.y
                        look: look
                        backend: data
                        desk: desk
                        panel: modelData.panel
                    }
                }
                // the top row part way out: early, half, late
                function depart() {
                    [0.2, 0.5, 0.75].forEach((at, i) => shows.itemAt(i).leaving = at);
                }
                // freezes the tiles part way, and one finished
                function pose() {
                    const hold = (frame, index, at, done) => {
                        const tile = shows.itemAt(frame).body.tiles()[index];
                        tile.progress = at;
                        tile.done = done;
                    };
                    hold(3, 2, 0.5, false);
                    hold(3, 3, 0.72, false);
                    hold(4, 3, 0.35, false);
                    hold(4, 4, 1, true);
                    shows.itemAt(5).body.turn = 0.45;
                }
            }

            Item {
                id: models
                width: 430
                height: 150
                visible: false
                Wall { anchors.fill: parent }
                Column {
                    Repeater {
                        model: ["a", "b", "c"]
                        delegate: Item {
                            id: row
                            required property string modelData
                            width: 430
                            height: 50
                            BarView {
                                width: 1920
                                height: 48
                                look: look
                                backend: data
                                desk: desk
                                options: Object.assign({}, prefs.value, { format: "full",
                                    workspaces: row.modelData, windowTitle: false, media: false })
                            }
                        }
                    }
                }
            }

            function grab(item, name, then) {
                item.grabToImage(result => {
                    result.saveToFile(shell.out + "/" + shell.style + "-" + name + ".png");
                    then();
                });
            }
            function arrange(changes) {
                const height = Number(Quickshell.env("YU_HEIGHT")) || prefs.value.height;
                stage.options = Object.assign({}, prefs.value, { height: height }, changes);
            }
            function pause(ms, then) {
                waiter.interval = ms;
                waiter.next = then;
                waiter.restart();
            }
            Timer {
                id: waiter
                property var next
                onTriggered: next()
            }
            Component.onCompleted: canvas.pause(900, () => {
                if (shell.scheme) {
                    // "mOnSurface" in a scheme file is the role "onSurface"
                    const read = JSON.parse(palette.text()).dark;
                    const roles = {};
                    for (const key in read)
                        if (typeof read[key] === "string")
                            roles[key.charAt(1).toLowerCase() + key.slice(2)] = read[key];
                    Tokens.namedScheme = roles;
                }
                if (Quickshell.env("YU_HEIGHT"))
                    stage.options = Object.assign({}, prefs.value, { height: Number(Quickshell.env("YU_HEIGHT")) });
                MediaSource.all = [
                    { dbusName: "spotify", identity: "Spotify", trackTitle: "Officially Missing You" },
                    { dbusName: "firefox", identity: "Firefox", trackTitle: "A video" }];
                Tray.items = Tray.items.concat([4, 5, 6, 7, 8].map(n => Tray.app(n, n === 7 ? { status: "NeedsAttention" } : null)));
                data.cpuHistory = [0.18, 0.14, 0.16, 0.09, 0.12, 0.23, 0.15, 0.11, 0.13, 0.09, 0.1, 0.09];
                data.memoryHistory = [0.36, 0.37, 0.37, 0.38, 0.39, 0.39, 0.39, 0.4, 0.4, 0.41, 0.41, 0.41];
                // the off-screen pointer rests on the launcher button
                desk.trayService = Tray.items[0].service;
                desk.controller.close();
                canvas.pause(800, () => canvas.grab(stage, "full", () => {
                    canvas.arrange({ format: "islands" });
                    canvas.pause(600, () => canvas.grab(stage, "islands", () => {
                        const item = shell.find(desk, "media");
                        desk.controller.click("media", item);
                        canvas.pause(700, () => canvas.grab(stage, "islands-panel", () => {
                            canvas.arrange({ format: "full" });
                            canvas.pause(700, () => canvas.grab(stage, "inplace", () => {
                                desk.controller.close();
                                stage.visible = false;
                                models.visible = true;
                                canvas.pause(600, () => canvas.grab(models, "models", () => {
                                    models.visible = false;
                                    sheet.visible = true;
                                    cards.model = shell.panels.length;
                                    canvas.pause(2600, () => canvas.grab(sheet, "panels", () => {
                                        cards.model = 0;
                                        sheet.visible = false;
                                        show.visible = true;
                                        shows.model = [
                                            { panel: "clock", x: 40, y: 30 }, { panel: "power", x: 920, y: 30 },
                                            { panel: "phone", x: 1410, y: 30 }, { panel: "power", x: 40, y: 810 },
                                            { panel: "power", x: 530, y: 810 }, { panel: "clock", x: 1030, y: 810 }];
                                        canvas.pause(2000, () => {
                                            show.pose();
                                            canvas.pause(700, () => canvas.grab(show, "show", () => {
                                                show.depart();
                                                canvas.pause(200, () => canvas.grab(show, "leaving", () => Qt.quit()));
                                            }));
                                        });
                                    }));
                                }));
                            }));
                        }));
                    }));
                }));
            })
        }
    }

    function find(item, name) {
        if (item.objectName === name)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const found = shell.find(item.children[i], name);
            if (found)
                return found;
        }
        return null;
    }
}
