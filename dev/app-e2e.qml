import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import Ryoku.Ui.Singletons

// Injected by dev/app-e2e.sh into the app's own shell.qml: clicks through Yu
// Settings the way a user would, checks what lands in the (temporary) settings
// files, follows a language change, and grabs every page in every style and both
// languages, failing on text that does not fit.
Item {
    id: driver

    property var target       // the app's Panel

    readonly property string job: Quickshell.env("YU_JOB")
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") + "/yu-panda"
    readonly property string out: Quickshell.env("YU_OUT")
    readonly property string home: Quickshell.env("YU_HOME")
    readonly property var pages: ["estilo", "launcher", "dock", "barra", "notificacoes"]
    readonly property var languages: ["en", "pt_BR"]

    property var steps: []
    property real plankWidth: 0
    property int at: 0

    anchors.fill: parent

    TestCase { id: input; name: "e2e"; when: false }

    function check(name, ok) { console.log("E2E", ok ? "ok  " : "FAIL", name); }

    function search(item, name) {
        if (!item || !item.visible)
            return null;
        if (item.objectName === name)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const found = driver.search(item.children[i], name);
            if (found)
                return found;
        }
        return null;
    }
    function find(name) { return driver.search(driver.target, name); }
    function click(name) {
        const item = driver.find(name);
        if (!item) {
            driver.check("found " + name, false);
            return;
        }
        driver.reveal(item);
        input.mouseClick(item);
    }
    // scroll the page until the item is inside the window
    function reveal(item) {
        // the style cards sit in a sideways slider: bring the card into its window
        const slider = driver.find("style-slider");
        if (slider) {
            let inside = false;
            for (let p = item; p && !inside; p = p.parent)
                inside = p === slider;
            if (inside) {
                const across = item.mapToItem(slider.contentItem, item.width / 2, 0);
                slider.contentX = Math.max(0, Math.min(slider.contentWidth - slider.width, across.x - slider.width / 2));
            }
        }
        const scroll = driver.find("page-scroll");
        if (!scroll)
            return;
        const at = item.mapToItem(scroll.contentItem, 0, item.height / 2);
        if (at.y >= scroll.contentY && at.y <= scroll.contentY + scroll.height)
            return;
        scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, at.y - scroll.height / 2));
    }

    // press on an item, carry it onto another and let go: `at` pixels from the
    // target's left edge, or its middle with -1
    function drag(from, to, at) {
        const item = driver.find(from), goal = driver.find(to);
        if (!item || !goal) {
            driver.check("found " + from + " and " + to, false);
            return;
        }
        const spot = goal.mapToItem(item, at < 0 ? goal.width / 2 : at, goal.height / 2);
        input.mousePress(item, 10, 10);
        input.mouseMove(item, 30, 14);
        input.mouseMove(item, spot.x, spot.y);
        input.mouseRelease(item, spot.x, spot.y);
    }

    FileView { id: reader; blockLoading: true; printErrors: false }
    FileView { id: writer; blockWrites: true; printErrors: false }
    function read(name) {
        reader.path = "";
        reader.path = driver.config + "/" + name;
        reader.reload();
        try {
            return JSON.parse(reader.text());
        } catch (e) {
            return ({});
        }
    }
    function write(name, data) {
        writer.path = driver.config + "/" + name;
        writer.setText(JSON.stringify(data));
    }
    function kitty(name) {
        reader.path = "";
        reader.path = Quickshell.env("XDG_CONFIG_HOME") + "/kitty/" + name;
        reader.reload();
        return reader.text();
    }
    function own(name, style) { return (driver.read(name).styles || {})[style] || {}; }
    // Ryoku's language, in the temporary shell.json the app watches
    function speak(lang) {
        writer.path = Quickshell.env("XDG_CONFIG_HOME") + "/ryoku/shell.json";
        writer.setText(JSON.stringify({ language: lang }));
    }
    function text(name) {
        const item = driver.find(name);
        return item ? String(item.text) : "";
    }

    // every visible text that was cut or runs out of its own box
    function cut(item, found) {
        if (!item || !item.visible)
            return found;
        if (item.truncated !== undefined && item.text !== undefined && item.width > 0) {
            // a chosen file's name may be cut: it is the user's, not ours
            const theirs = String(item.objectName) === "image-name" || String(item.text).endsWith(".png");
            if (!theirs && (item.truncated || item.contentWidth > item.width + 1))
                found.push(String(item.text));
        }
        for (let i = 0; i < item.children.length; i++)
            driver.cut(item.children[i], found);
        return found;
    }
    function fits(name) {
        const scroll = driver.find("page-scroll");
        const bad = driver.cut(driver.target, []);
        // the launcher sheet is taller than 800 px now: it scrolls down to its controls
        const tall = name.indexOf("-launcher-") >= 0;
        driver.check(name + " fits 1200 x 800", scroll.contentWidth <= scroll.width && (tall || scroll.contentHeight <= scroll.height));
        driver.check(name + " cuts no text" + (bad.length ? ": " + JSON.stringify(bad) : ""), bad.length === 0);
    }

    // the colours the design sheets are drawn in
    FileView { id: palette; blockLoading: true; printErrors: false }
    function paint() {
        const folder = "Yu " + driver.target.styleName(driver.target.styleId);
        palette.path = "";
        palette.path = Quickshell.shellPath("colorschemes/" + folder + "/" + folder + ".json");
        palette.reload();
        const read = JSON.parse(palette.text()).dark;
        const roles = {};
        for (const key in read)
            if (typeof read[key] === "string")
                roles[key.charAt(1).toLowerCase() + key.slice(2)] = read[key];
        // the test window's Tokens may be read-only: then the default scheme stays
        try { Tokens.namedScheme = roles; } catch (e) { console.log("E2E note: colours not set: " + e); }
    }

    function grab(name) {
        driver.target.grabToImage(result => result.saveToFile(driver.out + "/" + name + ".png"));
    }

    function renderSteps() {
        const list = [];
        for (const lang of driver.languages) {
            list.push(() => driver.speak(lang), () => {});
            for (const id of ["oriental-brutalismo", "galdr", "shizuka", "adwaita"]) {
                list.push(() => driver.target.chooseStyle(id));
                list.push(() => driver.paint());
                for (const page of driver.pages) {
                    const name = id + "-" + page + "-" + lang;
                    list.push(() => driver.target.page = page);
                    // the notification card plays its entrance (up to 1.2 s)
                    if (page === "notificacoes")
                        list.push(() => {}, () => {}, () => {}, () => {});
                    list.push(() => {
                        driver.fits(name);
                        driver.grab(name);
                    });
                    // the same page in the centred layout
                    if (page === "launcher") {
                        list.push(() => driver.click("mode-centered"));
                        list.push(() => {});
                        list.push(() => driver.grab(id + "-launcher-centred-" + lang));
                        list.push(() => driver.click("mode-fullscreen"));
                    }
                }
                // the dock preview with everything on, then without decorations
                list.push(() => driver.target.page = "dock");
                list.push(() => driver.target.setDock("launcherButton", true));
                list.push(() => {});
                list.push(() => {
                    driver.fits(id + "-dock-button-" + lang);
                    driver.grab(id + "-dock-button-" + lang);
                });
                list.push(() => driver.target.setDock("decor", false));
                list.push(() => {});
                list.push(() => driver.grab(id + "-dock-button-nodecor-" + lang));
                list.push(() => driver.target.resetDock());
                // every format and workspace model
                list.push(() => driver.target.page = "barra");
                list.push(() => driver.target.setBar("format", "islands"));
                list.push(() => driver.target.setBar("workspaces", "b"));
                list.push(() => driver.target.setBar("stats", false));
                list.push(() => {});
                list.push(() => driver.grab(id + "-barra-b-" + lang));
                list.push(() => driver.target.page = "estilo");
                list.push(() => driver.fits(id + "-estilo-changed-" + lang));
                list.push(() => driver.target.resetBar());
            }
            // the list of styles, the picture chooser and a failure message
            list.push(() => driver.target.page = "launcher");
            list.push(() => driver.click("style-selector"));
            list.push(() => driver.grab("extra-selector-" + lang));
            list.push(() => driver.click("style-selector"));
            list.push(() => driver.target.imagePicker.home = driver.home);
            list.push(() => driver.click("image-choose"));
            list.push(() => {});
            list.push(() => {
                driver.check("picker cuts no text " + lang, driver.cut(driver.target.imagePicker, []).length === 0);
                driver.grab("extra-picker-" + lang);
            });
            list.push(() => driver.target.imagePicker.close());
            list.push(() => driver.target.report(false, { text: "Could not apply the style colours", code: 1, detail: "" }));
            list.push(() => driver.grab("extra-error-" + lang));
            list.push(() => driver.target.report(true, null));
        }
        return list;
    }

    function checkSteps() {
        const t = () => driver.target;
        return [
            () => {
                driver.check("opens in the style of style.json", t().styleId === "galdr");
                driver.check("flat keys are the fallback", t().launcher.mode === "fullscreen" && t().launcher.iconSize === "tiny");
                driver.check("flat dock keys are the fallback", t().dock.floating === true && t().dock.media === true);
                driver.check("summary shows real state", driver.text("summary-launcher") === "Fullscreen · very small icons · with image");
                driver.check("English for \"en\"", driver.find("nav-estilo").text === "Style" && driver.find("nav-barra").text === "Top bar");
                driver.check("bar summary falls back to the flat keys",
                    driver.text("summary-barra") === "Islands · Runes on plates · 14 of 15 items");
                driver.click("adjust-launcher");
            },
            () => {
                driver.check("Adjust opens the page", t().page === "launcher");
                driver.check("image name is shown", driver.find("image-name").text === "sample picture.png");
                driver.check("thumbnail of the real image", driver.find("thumbnail") !== null);
                driver.click("mode-centered");
            },
            () => driver.click("size-medium"),
            () => driver.click("engine-duckduckgo"),
            () => driver.click("show-hero"),
            () => driver.click("image-remove"),
            () => {
                const mine = driver.own("launcher.json", "galdr");
                const all = driver.read("launcher.json");
                driver.check("writes layout into the style", mine.mode === "centered");
                driver.check("writes size, engine and switch", mine.iconSize === "medium" && mine.engine === "duckduckgo" && mine.hero === false);
                driver.check("remove asks for no image", mine.image === "none");
                driver.check("flat keys untouched", all.mode === "fullscreen" && all.iconSize === "tiny" && all.engine === "google" && all.image !== "");
                driver.check("unknown keys kept", all.mystery === 7);
                driver.check("controls follow", t().launcher.mode === "centered" && t().launcher.hero === false);
                driver.check("no thumbnail without image", driver.find("thumbnail") === null);
                driver.click("style-selector");
            },
            () => driver.click("pick-shizuka"),
            () => {
                driver.check("selector changes the style", t().styleId === "shizuka" && driver.read("style.json").style === "shizuka");
                driver.check("other style keeps the fallback", t().launcher.mode === "fullscreen" && t().launcher.hero === true);
                driver.click("mode-centered");
            },
            () => driver.click("show-media"),
            () => {
                driver.check("second style has its own value", driver.own("launcher.json", "shizuka").mode === "centered");
                driver.check("first style intact", driver.own("launcher.json", "galdr").hero === false && driver.own("launcher.json", "shizuka").hero === undefined);
                driver.click("reset");
            },
            () => {
                const all = driver.read("launcher.json");
                driver.check("reset clears this style only", all.styles.shizuka === undefined && all.styles.galdr.mode === "centered");
                driver.check("reset keeps the fallback", all.mode === "fullscreen" && t().launcher.mode === "fullscreen" && t().launcher.media === true);
                // an outside edit, with an unknown key inside a style
                all.styles.shizuka = { iconSize: "small", extra: "x" };
                driver.write("launcher.json", all);
            },
            () => {},
            () => {
                driver.check("outside edit applies live", t().launcher.iconSize === "small");
                driver.click("reset");
            },
            () => {
                const mine = driver.own("launcher.json", "shizuka");
                driver.check("reset keeps unknown style keys", mine.extra === "x" && mine.iconSize === undefined);
                t().imagePicker.home = driver.home;
                driver.click("image-choose");
            },
            () => {},
            () => {
                driver.check("picker opens", t().imagePicker.active);
                driver.click("file-other.png");
            },
            () => {
                const image = driver.own("launcher.json", "shizuka").image || "";
                driver.check("picker saves a file URL", image.indexOf("file://") === 0 && image.endsWith("/Pictures/other.png"));
                driver.check("picker closes", !t().imagePicker.active);
                driver.check("thumbnail after choosing", driver.find("thumbnail") !== null);
                driver.click("image-choose");
            },
            () => input.keyClick(Qt.Key_Escape),
            () => {
                driver.check("escape closes the picker", !t().imagePicker.active);
                driver.click("nav-dock");
            },
            () => driver.click("dock-floating"),
            () => driver.click("dock-media"),
            () => driver.click("dock-decor"),
            () => {
                driver.check("preview drops the side decorations", driver.find("dock-preview-skin").look.sideDecor === false);
                driver.check("preview has no launcher button yet", driver.find("dock-preview-button") === null);
                driver.plankWidth = driver.find("dock-preview-plank").width;
                driver.click("dock-launcherButton");
            },
            () => {
                driver.check("preview shows the launcher button", driver.find("dock-preview-button") !== null
                    && driver.find("dock-preview-plank").width > driver.plankWidth);
                driver.check("launcher button is saved", driver.own("dock.json", "shizuka").launcherButton === true);
                const mine = driver.own("dock.json", "shizuka");
                const all = driver.read("dock.json");
                driver.check("dock writes into the style", mine.floating === false && mine.media === false && mine.decor === false);
                driver.check("dock flat keys untouched", all.floating === true && all.media === true && all.decor === true);
                driver.check("preview follows the switches", driver.find("dock-preview-music") === null);
                driver.click("nav-estilo");
            },
            () => {
                driver.check("dock summary", driver.text("summary-dock") === "On the edge · no music · no decorations · with launcher button");
                driver.click("adjust-dock");
            },
            () => driver.click("reset"),
            () => {
                driver.check("dock reset", driver.read("dock.json").styles === undefined && t().dock.floating === true
                    && t().dock.launcherButton === false);
                driver.click("nav-barra");
            },
            // ── the top bar page ────────────────────────────────────────
            () => {
                driver.check("top bar page opens", t().page === "barra" && driver.find("format-full") !== null);
                driver.check("bar flat keys are the fallback", t().bar.format === "islands" && t().bar.stats === false
                    && t().bar.layout.hidden.indexOf("stats") >= 0
                    && t().bar.workspaces === "a" && t().bar.settingsButton === true);
                driver.click("format-full");
            },
            () => driver.click("height-56"),
            () => driver.click("chip-workspaces"),
            () => driver.click("workspaces-c"),
            () => driver.click("count-3"),
            () => driver.click("bar-workspaceDot"),
            () => driver.click("chip-clock"),
            () => driver.click("bar-date"),
            () => driver.click("bar-weather"),
            () => driver.click("chip-tray"),
            () => driver.click("tray-less"),
            () => driver.click("tray-color-original"),
            () => driver.click("tray-size-large"),
            () => driver.click("bar-trayAlert"),
            () => driver.click("chip-menu"),
            () => driver.click("left-launcher"),
            () => driver.click("chip-media"),
            () => driver.click("item-hide"),
            () => driver.click("chip-stats"),
            () => driver.click("item-show"),
            // drag the volume to the start of the left zone
            () => driver.drag("chip-volume", "chip-menu", 2),
            () => driver.drag("chip-power", "zone-hidden", -1),
            () => {},
            () => {
                const mine = driver.own("bar.json", "shizuka");
                driver.check("a dragged chip lands where it was dropped", mine.layout.left[0] === "volume"
                    && mine.layout.left[1] === "menu" && mine.layout.right.indexOf("volume") < 0);
                driver.check("hidden by the button and by the shelf", mine.layout.hidden.indexOf("media") >= 0
                    && mine.layout.hidden.indexOf("power") >= 0 && mine.layout.hidden.indexOf("stats") < 0);
                driver.check("the preview follows", driver.find("preview-volume") !== null
                    && driver.find("preview-media") === null);
                driver.check("a drag shows the item's options", driver.find("options-title").text === "Power button");
                driver.click("preview-bar");
            },
            () => {
                const mine = driver.own("bar.json", "shizuka");
                driver.check("the bar's own options come back", driver.find("height-56") !== null);
                driver.check("bar writes the item options", mine.workspaceCount === 3 && mine.workspaceDot === false
                    && mine.date === false && mine.weather === false && mine.trayMax === 4 && mine.trayColor === "original"
                    && mine.traySize === "large" && mine.trayAlert === false && mine.leftButton === "launcher");
                driver.click("nav-notificacoes");
            },
            () => driver.click("osd-side"),
            () => {
                driver.check("the pill position is kept per style", driver.own("osd.json", "shizuka").position === "side"
                    && t().osd.position === "side");
                driver.click("nav-barra");
            },
            () => {},
            () => {
                const mine = driver.own("bar.json", "shizuka");
                const all = driver.read("bar.json");
                driver.check("bar writes format and model", mine.format === "full" && mine.workspaces === "c"
                    && mine.height === 56 && t().bar.height === 56);
                driver.check("bar flat and unknown keys stay", all.format === "islands" && all.stats === false && all.mystery === 3);
                driver.click("nav-estilo");
            },
            () => {
                driver.check("bar summary", driver.text("summary-barra") === "Full bar · Brush numbers · 13 of 15 items");
                driver.write("style.json", { style: "galdr" });
            },
            () => {},
            () => {
                driver.check("another style keeps its own bar", t().bar.format === "islands" && t().bar.workspaces === "a");
                driver.click("nav-barra");
            },
            () => driver.click("chip-workspaces"),
            () => driver.click("workspaces-b"),
            () => {
                driver.check("second style has its own model", driver.own("bar.json", "galdr").workspaces === "b"
                    && driver.own("bar.json", "shizuka").workspaces === "c");
                driver.click("reset");
            },
            () => {
                const all = driver.read("bar.json");
                driver.check("bar reset clears this style only", all.styles.galdr === undefined && all.styles.shizuka.workspaces === "c"
                    && all.format === "islands" && t().bar.workspaces === "a");
                driver.write("style.json", { style: "shizuka" });
            },
            () => {},
            // ── one monitor's own bar ───────────────────────────────────
            () => {
                t().screenNames = ["DP-1", "HDMI-A-2"];
                driver.click("nav-barra");
            },
            () => driver.click("monitor-HDMI-A-2"),
            () => driver.click("preview-bar"),
            () => driver.click("height-32"),
            () => {},
            () => {
                const all = driver.read("bar.json");
                driver.check("a monitor keeps its own value", all.monitors["HDMI-A-2"].styles.shizuka.height === 32
                    && all.styles.shizuka.height === 56 && t().bar.height === 32 && t().bar.workspaces === "c");
                driver.click("monitor-");
            },
            () => {
                driver.check("all monitors is untouched", t().bar.height === 56);
                driver.click("monitor-HDMI-A-2");
            },
            () => driver.click("reset"),
            () => {},
            () => {
                const all = driver.read("bar.json");
                driver.check("reset forgets the monitor only", all.monitors === undefined
                    && all.styles.shizuka.height === 56 && t().bar.height === 56);
                driver.click("nav-estilo");
            },
            // ── the dark terminal ───────────────────────────────────────
            () => driver.click("dark-terminal"),
            () => {},
            () => {
                driver.check("dark terminal writes the palette", t().darkTerminal === true
                    && driver.kitty("yu-dark.conf").indexOf("background #1C1B19") >= 0
                    && driver.kitty("user.conf") === "globinclude yu-dark.conf\n");
            },
            () => driver.click("use-oriental-brutalismo"),
            () => {},
            () => {
                driver.check("the palette follows the style", driver.kitty("yu-dark.conf").indexOf("background #171717") >= 0
                    && driver.kitty("user.conf") === "globinclude yu-dark.conf\n");
                driver.click("dark-terminal");
            },
            () => {},
            () => {
                driver.check("off removes the palette", t().darkTerminal === false && driver.kitty("yu-dark.conf") === "");
                driver.write("style.json", { style: "shizuka" });
            },
            () => {},
            () => driver.click("use-oriental-brutalismo"),
            () => {
                driver.check("card button changes the style", t().styleId === "oriental-brutalismo");
                driver.click("use-colors");
            },
            () => driver.click("use-galdr"),
            () => {},
            () => {
                driver.check("colour switch is saved", driver.read("app.json").useStyleColors === true);
                driver.click("wallpaper-colors");
            },
            () => {},
            () => driver.click("nav-notificacoes"),
            () => driver.click("send-test"),
            () => {},
            () => {
                driver.check("test notification reports", t().message === "Notification sent.");
                driver.speak("pt_BR");
            },
            () => {},
            () => {
                driver.check("a language change applies live to the message", t().message === "Notificação enviada.");
                driver.check("and to the menu", driver.find("nav-barra").text === "Barra superior");
                driver.click("nav-estilo");
            },
            () => {
                driver.check("and to the summaries", driver.text("summary-barra") === "Ilhas · Runas em placa · 14 de 15 itens");
                t().report(false, { text: "Could not send the notification", code: 2, detail: "boom" });
                driver.check("failure message in words", t().message === "Não foi possível enviar a notificação (código 2): boom");
                t().report(false, { text: "Could not send the notification", unstarted: true });
                driver.check("unstarted program in words", t().message.endsWith("o programa necessário não pôde ser iniciado."));
                t().report(true, null);
                driver.click("nav-notificacoes");
            },
            () => driver.click("send-test"),
            () => {},
            () => driver.speak("en"),
            () => {},
            () => {
                driver.check("back to English live", driver.find("nav-estilo").text === "Style");
                // two quick changes, one for each of two styles
                t().setDock("media", false);
                t().chooseStyle("shizuka");
                t().setDock("floating", false);
            },
            () => {},
            () => {
                driver.check("quick changes land in their own style",
                    driver.own("dock.json", "galdr").media === false && driver.own("dock.json", "galdr").floating === undefined
                    && driver.own("dock.json", "shizuka").floating === false);
                driver.write("style.json", { style: "galdr" });
            },
            () => {},
            () => {
                driver.check("style.json edit applies live", t().styleId === "galdr" && t().dock.media === false);
                driver.target.page = "launcher";
            },
            // a window smaller than the sheet scrolls
            () => {
                driver.anchors.fill = undefined;
                const scroll = driver.find("page-scroll");
                driver.check("no horizontal scrolling at 1200 x 800", scroll.contentWidth <= scroll.width);
                driver.check("the launcher sheet scrolls at 1200 x 800", scroll.contentHeight > scroll.height);
                driver.target.anchors.fill = undefined;
                driver.target.width = 900;
                driver.target.height = 560;
            },
            () => {
                const scroll = driver.find("page-scroll");
                driver.check("small window scrolls both ways", scroll.contentWidth > scroll.width && scroll.contentHeight > scroll.height);
                scroll.contentY = scroll.contentHeight - scroll.height;
                scroll.contentX = scroll.contentWidth - scroll.width;
            },
            () => driver.click("engine-google"),
            () => {
                driver.check("bottom controls reachable when small", driver.own("launcher.json", "galdr").engine === "google");
                driver.find("page-scroll").contentX = 0;
                driver.find("page-scroll").contentY = 0;
                driver.grab("extra-small");
            }
        ];
    }

    Timer {
        id: clock
        interval: 450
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
            if (driver.job === "render") {
                driver.paint();
                driver.steps = driver.renderSteps();
            } else {
                driver.steps = driver.checkSteps();
            }
            clock.start();
        }
    }
}
