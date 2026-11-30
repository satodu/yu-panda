import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import Ryoku.Ui.Singletons
import "dock/styles"

// Injected by dev/dock-e2e.sh beside the dock: points, clicks and changes the
// settings the way the desktop would, checks the geometry and grabs pictures.
Item {
    id: driver

    property var dock
    property var canvas
    property var apps         // stand-in for the shell's Dock service
    property var media
    property var shellState

    readonly property string config: Quickshell.env("XDG_CONFIG_HOME")
    readonly property string out: Quickshell.env("YU_OUT")
    readonly property var styles: ["oriental-brutalismo", "galdr", "shizuka"]
    readonly property var edges: ["bottom", "top", "left", "right"]
    readonly property bool horizontal: driver.apps.edge === "bottom" || driver.apps.edge === "top"

    property var steps: []
    property int at: 0
    property int writes: 0

    TestCase { id: input; name: "e2e"; when: false }

    function check(name, ok) { console.log("E2E", ok ? "ok  " : "FAIL", name); }

    FileView { id: writer; blockWrites: true; printErrors: false }
    function write(path, data) {
        writer.path = driver.config + "/" + path;
        writer.setText(JSON.stringify(data));
    }
    // written with a counter so that each call is a change: Ryoku's I18n can
    // trail one change behind
    function speak(lang) { driver.write("ryoku/shell.json", { language: lang, n: ++driver.writes }); }
    function option(values) { driver.write("yu-panda/dock.json", Object.assign({ n: ++driver.writes }, values)); }

    function all(item, test, found) {
        if (!item || !item.visible)
            return found;
        if (test(item))
            found.push(item);
        for (let i = 0; i < item.children.length; i++)
            driver.all(item.children[i], test, found);
        return found;
    }
    function find(test) { return driver.all(driver.dock, test, [])[0] || null; }
    function plank() { return driver.find(i => i.buttonHovered !== undefined); }
    function button() { return driver.find(i => i.brush !== undefined && i.glyph !== undefined); }
    function pill() { return driver.find(i => i.textLength !== undefined && i.wipe === undefined && i.showTicks !== undefined); }
    function tag() { return driver.find(i => i.held !== undefined && i.runes !== undefined); }
    function tiles() { return driver.all(driver.dock, i => i.appId !== undefined && i.distance !== undefined, []); }
    function shows(text) { return driver.find(i => i.text !== undefined && String(i.text) === text) !== null; }

    // an item's box on the screen
    function box(item) {
        const p = item.mapToItem(driver.canvas, 0, 0);
        return Qt.rect(p.x, p.y, item.width, item.height);
    }
    function onScreen(r) { return r.x >= -0.5 && r.y >= -0.5 && r.x + r.width <= 1920.5 && r.y + r.height <= 1080.5; }
    function inside(a, b) {
        return a.x >= b.x - 0.5 && a.y >= b.y - 0.5 && a.x + a.width <= b.x + b.width + 0.5 && a.y + a.height <= b.y + b.height + 0.5;
    }
    function apart(a, b) {
        return a.x + a.width <= b.x + 0.5 || b.x + b.width <= a.x + 0.5 || a.y + a.height <= b.y + 0.5 || b.y + b.height <= a.y + 0.5;
    }
    function point(item) { input.mouseMove(item, item.width / 2, item.height / 2); }
    function leave() { input.mouseMove(driver.canvas, 960, 540); }

    // the dock and what stands around it, cropped out of the screen
    FileView { id: palette; blockLoading: true; printErrors: false }
    function paint(style) {
        const folder = "Yu " + (style === "oriental-brutalismo" ? "Oriental Brutalismo" : style === "galdr" ? "Galdr" : "Shizuka");
        palette.path = "";
        palette.path = Quickshell.shellPath("colorschemes/" + folder + "/" + folder + ".json");
        palette.reload();
        const read = JSON.parse(palette.text()).dark;
        const roles = {};
        for (const key in read)
            if (typeof read[key] === "string")
                roles[key.charAt(1).toLowerCase() + key.slice(2)] = read[key];
        Tokens.namedScheme = roles;
    }
    function grab(name) {
        const edge = driver.apps.edge;
        const across = 240;
        const rect = edge === "bottom" ? Qt.rect(360, 1080 - across / 2, 1200, across / 2)
            : edge === "top" ? Qt.rect(360, 0, 1200, across / 2)
            : edge === "left" ? Qt.rect(0, 0, across, 1080) : Qt.rect(1920 - across, 0, across, 1080);
        shot.sourceRect = rect;
        shot.width = rect.width;
        shot.height = rect.height;
        shot.scheduleUpdate();
        Qt.callLater(() => shot.grabToImage(result => result.saveToFile(driver.out + "/" + name + ".png")));
    }
    ShaderEffectSource {
        id: shot
        sourceItem: driver.canvas
        live: false
        // drawn off the screen, only to be grabbed
        x: 4000
    }

    function geometry(name, music) {
        const p = driver.plank(), b = driver.button(), t = driver.tiles();
        driver.check(name + " has plank, button and apps", p !== null && b !== null && t.length === driver.apps.apps);
        if (!p || !b)
            return;
        const look = p.look;
        const length = driver.horizontal ? p.width : p.height;
        driver.check(name + " plank length counts the button",
            length === look.lead + look.buttonSpace + driver.apps.apps * look.slot + look.tail && look.buttonSpace > look.slot);
        driver.check(name + " plank on screen", driver.onScreen(driver.box(p)));
        driver.check(name + " button inside the plank", driver.inside(driver.box(b), driver.box(p)));
        driver.check(name + " button before the first app, apart from all", t.every(a => driver.apart(driver.box(a), driver.box(b)))
            && (driver.horizontal ? driver.box(b).x < driver.box(t[0]).x : driver.box(b).y < driver.box(t[0]).y));
        driver.check(name + " apps inside the plank", t.every(a => driver.inside(driver.box(a), driver.box(p))));
        const pill = driver.pill();
        driver.check(name + (music ? " pill beside the plank, on screen" : " no pill"),
            music ? pill !== null && driver.onScreen(driver.box(pill)) && driver.apart(driver.box(pill), driver.box(p))
                : pill === null);
    }

    function lookSteps(style, edge) {
        const name = style + "-" + edge;
        return [
            () => {
                driver.media.present = false;
                driver.apps.edge = edge;
                driver.leave();
            },
            () => {},
            () => {
                driver.geometry(name, false);
                driver.point(driver.button());
            },
            () => {},
            () => {
                const p = driver.plank(), tag = driver.tag();
                driver.check(name + " pointing at the button names it", p.buttonHovered && tag !== null && tag.held === "Applications");
                driver.check(name + " nothing magnifies", p.hoverIndex === -1 && driver.tiles().every(a => a.distance === 99));
                driver.check(name + " name tag on screen", tag !== null && driver.onScreen(driver.box(tag)));
                driver.grab(name + "-hover");
            },
            () => {},
            () => driver.point(driver.tiles()[0]),
            () => {
                const p = driver.plank(), tag = driver.tag();
                driver.check(name + " the first app still magnifies", !p.buttonHovered && p.hoverIndex === 0
                    && driver.tiles()[0].distance === 0 && tag !== null && tag.held === "Name of app0");
                driver.leave();
                driver.media.present = true;
            },
            () => {}, () => {}, () => {},
            () => {
                driver.geometry(name + " music", true);
                driver.grab(name);
            },
            () => {}
        ];
    }

    function allSteps() {
        let list = [];
        for (const style of driver.styles) {
            list.push(() => driver.write("yu-panda/style.json", { style: style }), () => driver.paint(style), () => {});
            for (const edge of driver.edges)
                list = list.concat(driver.lookSteps(style, edge));
            // floating, hiding itself, with the pill
            list.push(
                () => {
                    driver.option({ launcherButton: true, floating: true, media: true });
                    driver.apps.edge = "bottom";
                    driver.apps.config = { size: 44, autohide: true, magnify: true };
                    driver.apps.anyFocused = true;
                    driver.leave();
                },
                () => {}, () => {}, () => {},
                () => {
                    const p = driver.plank();
                    driver.check(style + " hidden: only the sliver is left", !driver.dock.revealed && driver.box(p).y >= 1080 - 4);
                    input.mouseMove(driver.canvas, driver.box(p).x + p.width / 2, 1078);
                },
                () => {}, () => {},
                () => {
                    const p = driver.plank();
                    driver.check(style + " the edge strip brings it back, floating", driver.dock.revealed
                        && Math.round(driver.box(p).y + p.height) === 1080 - driver.dock.edgeGap && driver.dock.edgeGap > 0);
                    driver.geometry(style + " floating", true);
                    driver.point(driver.button());
                },
                () => {},
                () => {
                    driver.check(style + " pointing at the button keeps it shown", driver.dock.revealed);
                    driver.shellState.asked = [];
                    input.mouseClick(driver.button());
                },
                () => {
                    driver.check(style + " click opens the launcher of this monitor", driver.shellState.slice.launcherOpen
                        && driver.shellState.asked.join() === "TEST");
                    driver.grab(style + "-floating");
                },
                () => input.mouseClick(driver.button()),
                () => {
                    driver.check(style + " a second click closes it", !driver.shellState.slice.launcherOpen);
                    driver.check(style + " no app was opened", driver.apps.calls.length === 0);
                    driver.dock.stageEditing = true;
                },
                () => input.mouseClick(driver.button()),
                () => {
                    driver.check(style + " the Stage Editor leaves it inert", !driver.shellState.slice.launcherOpen);
                    driver.dock.stageEditing = false;
                    driver.apps.config = { size: 64, autohide: false, magnify: true };
                    driver.apps.anyFocused = false;
                    driver.apps.apps = 24;
                    driver.apps.edge = "left";
                    driver.leave();
                },
                () => {}, () => {}, () => {},
                () => {
                    driver.geometry(style + " 24 apps on a side edge", true);
                    driver.grab(style + "-crowded");
                },
                () => {},
                () => {
                    driver.apps.apps = 5;
                    driver.apps.config = { size: 44, autohide: false, magnify: true };
                    driver.apps.edge = "bottom";
                    driver.option({ media: true });
                },
                () => {}, () => {},
                () => {
                    const p = driver.plank(), look = p.look;
                    driver.check(style + " switched off live: no button, the old length", driver.button() === null
                        && p.width === look.lead + 5 * look.slot + look.tail && look.buttonSpace === 0);
                    driver.option({ launcherButton: true, media: true });
                }
            );
        }
        list.push(
            () => {
                driver.media.radio = true;
                driver.speak("pt_BR");
            },
            () => driver.speak("pt_BR"),
            () => {
                driver.media.present = true;
                driver.option({ launcherButton: true, media: true });
            },
            () => {}, () => {},
            () => driver.point(driver.button()),
            () => {},
            () => {
                driver.check("the name tag follows the language", driver.tag() !== null && driver.tag().held === "Aplicativos");
                driver.point(driver.pill());
            },
            () => {}, () => {},
            () => driver.check("the music card too", driver.shows("AO VIVO")),
            // ── another source ──────────────────────────────────────────
            () => {
                driver.media.radio = false;
                const player = (name, title) => ({ dbusName: name, identity: name, trackTitle: title,
                    trackArtist: "Someone", trackAlbum: "", isPlaying: false, canTogglePlaying: true,
                    canGoNext: false, canGoPrevious: false, canSeek: false, length: 90, position: 5,
                    positionChanged: () => {} });
                MediaSource.all = [player("Firefox", "A video"), player("Spotify", "Another song")];
                MediaSource.select("Spotify");
            },
            () => {}, () => {},
            () => {
                driver.check("the pill and card show the chosen source", driver.shows("Another song")
                    && !driver.shows("A video"));
                const pick = driver.find(i => i.objectName === "sourcePick");
                driver.check("the card names it and offers the next", pick !== null
                    && pick.text.indexOf("⇄") > 0 && pick.text.toLowerCase().indexOf("spotify") >= 0);
                if (pick)
                    input.mouseClick(pick, pick.width / 2, pick.height / 2);
            },
            () => {}, () => {},
            () => {
                driver.check("a click goes on to the next: Auto", MediaSource.automatic
                    && driver.shows("A song with a rather long title that will not fit"));
                MediaSource.all = [];
            }
        );
        return list;
    }

    Timer {
        id: clock
        interval: 300
        repeat: true
        onTriggered: {
            if (driver.at >= driver.steps.length) {
                clock.stop();
                console.log("E2E done");
                Qt.quit();
                return;
            }
            driver.steps[driver.at++]();
        }
    }
    Timer {
        interval: 900
        running: true
        onTriggered: {
            driver.steps = driver.allSteps();
            clock.start();
        }
    }
}
