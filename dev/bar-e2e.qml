pragma ComponentBehavior: Bound

import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import shell.services

// Driven by dev/bar-e2e.sh: uses the bar with the pointer and the keyboard, the
// way a user would, over stand-in services that only note what was asked of them.
// `bar` is the real Scene.qml wiring (its layer surface made a plain item),
// `second` the same for another monitor.
Item {
    id: driver

    property var bar
    property var second
    readonly property var desk: driver.bar.testDesk
    readonly property var facts: driver.bar.testData
    readonly property var hover: driver.desk.controller
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") + "/yu-panda"
    readonly property string style: Quickshell.env("YU_STYLE")
    readonly property string other: driver.style === "galdr" ? "shizuka" : "galdr"

    TestCase { id: input; name: "e2e"; when: false }
    FileView { id: writer; blockWrites: true; printErrors: false }
    function write(name, value) {
        writer.path = driver.config + "/" + name;
        writer.setText(JSON.stringify(value));
    }

    property int failures: 0
    function check(name, ok) {
        console.log("E2E", ok ? "ok  " : "FAIL", name);
        if (!ok)
            driver.failures++;
    }

    function find(item, name) {
        if (item.objectName === name && item.visible)
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const found = driver.find(item.children[i], name);
            if (found)
                return found;
        }
        return null;
    }
    function item(name) {
        const found = driver.find(driver.desk, name);
        if (!found)
            driver.check("finds " + name, false);
        return found || driver.desk;
    }
    function over(name) {
        const it = driver.item(name);
        input.mouseMove(it, it.width / 2, it.height / 2);
    }
    // a point of the desk with nothing on it
    function away() { input.mouseMove(driver.desk, 700, 900); }
    function click(name, x, y) {
        const it = driver.item(name);
        input.mouseClick(it, x === undefined ? it.width / 2 : x, y === undefined ? it.height / 2 : y);
    }
    function wheel(name, up) {
        const it = driver.item(name);
        input.mouseWheel(it, it.width / 2, it.height / 2, 0, up ? 120 : -120);
    }
    function key(k) { input.keyClick(k); }
    function hold(name) {
        const it = driver.item(name);
        input.mousePress(it, it.width / 2, it.height / 2);
    }
    function letGo(name) {
        const it = driver.item(name);
        input.mouseRelease(it, it.width / 2, it.height / 2);
    }
    // everything run through the stand-in spawner, one command a line
    function spawned(text) { return driver.noted().some(e => e === "act spawn " + text); }
    FileView { id: phoneFile; blockLoading: true; printErrors: false }
    function phoneData() {
        phoneFile.path = driver.config + "/../phone.json";
        phoneFile.reload();
        return JSON.parse(phoneFile.text());
    }

    // what the stand-ins noted since the last mark()
    property int marked: 0
    function mark() { driver.marked = Act.entries.length; }
    function noted() { return Act.entries.slice(driver.marked).filter(e => e.indexOf("act ") === 0); }
    function did(line) { return driver.noted().indexOf("act " + line) >= 0; }
    function quiet() { return driver.noted().length === 0; }
    // opens a panel pinned, from nothing
    function pinned(panel, name) {
        driver.hover.close();
        driver.click(name);
        driver.mark();
        return driver.hover.open === panel;
    }

    // each step: [delay before it, function]
    property var steps: []
    property int at: 0
    function step(delay, fn) { driver.steps.push([delay, fn]); }
    Timer {
        id: clockwork
        onTriggered: {
            try {
                driver.steps[driver.at][1]();
            } catch (e) {
                driver.check("step " + driver.at + " ran: " + e, false);
            }
            driver.at++;
            driver.next();
        }
    }
    function next() {
        if (driver.at >= driver.steps.length) {
            console.log("E2E done", driver.failures);
            Qt.quit();
            return;
        }
        clockwork.interval = Math.max(1, driver.steps[driver.at][0]);
        clockwork.restart();
    }

    Component.onCompleted: {
        driver.plan();
        driver.next();
    }

    function plan() {
        const s = driver.step;

        s(1200, () => {
            driver.hover.close();
            driver.check("reads the active style", driver.desk.look.style.id === driver.style);
            driver.check("default options: full bar, model a", driver.desk.options.format === "full"
                && driver.desk.options.workspaces === "a");
            driver.check("reserves 48 px", driver.bar.exclusiveZone === 48);
            driver.check("takes no keyboard at rest", driver.bar.takesKeyboard === false);
            driver.check("input only on the strip at rest", driver.desk.stripMask.height === 48
                && driver.desk.panelMask.width === 0 && driver.desk.outsideMask.width === 0);
            driver.check("shows this monitor's five workspaces", driver.facts.workspaces.length === 5);
            driver.check("nothing costly polls beyond the bar", !driver.facts.watched("processes")
                && !driver.facts.watched("traffic") && !driver.facts.watched("apps"));
            driver.check("each bar claims the sampling", driver.facts.sampling && Sysinfo.owners.length === 2);
            driver.away();
        });

        // ── hover ───────────────────────────────────────────────────────
        s(300, () => { driver.over("clock"); });
        s(100, () => driver.check("a panel waits before opening", driver.hover.open === ""));
        s(500, () => {
            driver.check("resting on the clock opens its panel", driver.hover.open === "clock");
            driver.check("a hover panel is not pinned", !driver.hover.pinned && !driver.bar.takesKeyboard);
            driver.check("the panel takes input", driver.desk.panelMask.width === 848);
            const frame = driver.desk.panelFrame, clock = driver.item("clock");
            const centre = clock.mapToItem(driver.desk, clock.width / 2, 0).x;
            driver.check("the panel hangs under its item", Math.abs(frame.x + frame.width / 2 - centre) <= 2);
            driver.away();
        });
        s(100, () => input.mouseMove(driver.desk.panelFrame, 200, 120));
        s(600, () => {
            driver.check("moving onto the panel keeps it", driver.hover.open === "clock");
            driver.away();
        });
        s(100, () => driver.check("leaving waits a moment", driver.hover.open === "clock"));
        s(500, () => {
            driver.check("leaving closes a hover panel", driver.hover.open === "");
            driver.over("network");
        });
        s(500, () => driver.over("volume"));
        s(250, () => {
            driver.check("the next item switches quickly", driver.hover.open === "sound");
            const frame = driver.desk.panelFrame;
            driver.check("a panel stays on the screen", frame.x >= 12 && frame.x + frame.width <= 1920 - 12);
            input.mouseClick(frame, 200, 20);
        });
        s(100, () => {
            driver.check("using a hover panel pins it", driver.hover.pinned);
            driver.away();
        });
        s(600, () => {
            driver.check("a pinned panel ignores leaving", driver.hover.open === "sound");
            driver.over("clock");
        });
        s(600, () => {
            driver.check("a pinned panel ignores hover", driver.hover.open === "sound");
            driver.check("pinned takes the keyboard and outside clicks", driver.bar.takesKeyboard
                && driver.desk.outsideMask.height > 900);
            driver.mark();
            driver.key(Qt.Key_Escape);
        });
        s(200, () => {
            driver.check("escape closes", driver.hover.open === "" && !driver.bar.takesKeyboard);
            driver.check("and hands the keyboard back", driver.did("restoreFocus"));
            driver.click("network");
        });
        s(200, () => {
            driver.check("a click pins", driver.hover.open === "network" && driver.hover.pinned);
            driver.click("outside", 700, 800);
        });
        s(200, () => {
            driver.check("a click outside closes", driver.hover.open === "");
            driver.click("bluetooth");
        });
        s(200, () => driver.click("bluetooth"));
        s(200, () => {
            driver.check("a second click closes", driver.hover.open === "");
            driver.away();
        });

        // ── sound ───────────────────────────────────────────────────────
        s(400, () => { driver.mark(); driver.wheel("volume", true); });
        s(100, () => {
            driver.check("the wheel on the volume raises it", driver.did("volume output 69"));
            driver.check("opens sound", driver.pinned("sound", "volume"));
        });
        s(400, () => {
            const slider = driver.item("outputLevel");
            driver.mark();
            input.mousePress(slider, slider.width * 0.9, 12);
            input.mouseMove(slider, slider.inset + (slider.width - 2 * slider.inset) * 0.25, 12);
            input.mouseRelease(slider, slider.inset + (slider.width - 2 * slider.inset) * 0.25, 12);
        });
        s(100, () => {
            driver.check("dragging the output slider sets the volume", driver.did("volume output 25"));
            driver.mark();
            driver.wheel("inputLevel", false);
        });
        s(100, () => {
            driver.check("the wheel on a slider steps", driver.did("volume input 75"));
            driver.mark();
            driver.click("device-alsa_output.hdmi");
        });
        s(100, () => {
            driver.check("a device row switches the output", driver.did("setOutput alsa_output.hdmi"));
            driver.mark();
            driver.click("muteAll");
        });
        s(100, () => {
            driver.check("mute all mutes both", driver.did("mute monitor true") && driver.did("mute input true"));
            driver.mark();
            driver.click("muteAll");
        });
        s(100, () => driver.check("and unmutes both", driver.did("mute monitor false")
            && driver.did("mute input false")));

        // ── bluetooth ───────────────────────────────────────────────────
        s(100, () => driver.check("opens bluetooth", driver.pinned("bluetooth", "bluetooth")));
        s(400, () => driver.click("bt-00:00:00:00:00:01"));
        s(100, () => {
            driver.check("a connected device disconnects", driver.did("btDisconnect WH-1000XM5"));
            driver.mark();
            driver.click("bt-00:00:00:00:00:02");
        });
        s(100, () => {
            driver.check("a paired device connects", driver.did("btConnect Teclado K380"));
            driver.mark();
            driver.click("search");
        });
        s(100, () => {
            driver.check("search starts discovery", Act.entries.indexOf("poll bluetoothSearch true") >= 0);
            driver.mark();
            driver.hover.close();
        });
        s(200, () => {
            driver.check("closing stops discovery", Act.entries.slice(driver.marked)
                .indexOf("poll bluetoothSearch false") >= 0);
            driver.pinned("bluetooth", "bluetooth");
        });
        s(400, () => driver.click("headerSwitch"));
        s(200, () => {
            driver.check("the switch turns the radio off", driver.did("bluetooth false"));
            driver.mark();
            driver.click("headerSwitch");
        });
        s(200, () => driver.check("and on", driver.did("bluetooth true")));

        // ── network ─────────────────────────────────────────────────────
        s(100, () => driver.check("opens network", driver.pinned("network", "network")));
        s(400, () => {
            driver.check("traffic is measured while it is open", driver.facts.watched("traffic"));
            driver.check("shows the address", driver.facts.address === "192.168.0.12");
            driver.mark();
            driver.click("ap-Cafeteria");
        });
        s(100, () => {
            driver.check("an open network joins", driver.did("connectWifi Cafeteria"));
            driver.mark();
            driver.click("headerSwitch");
        });
        s(100, () => {
            driver.check("the switch turns wifi off", driver.did("wifi false"));
            driver.click("headerSwitch");
        });
        s(100, () => { driver.mark(); driver.click("ap-Vizinho 2G"); });
        s(200, () => {
            driver.check("a protected network opens the Hub, not a guess",
                driver.did("spawn ryoku-shell hub open connections")
                && !driver.did("connectWifi Vizinho 2G") && driver.hover.open === "");
            driver.check("traffic stops with the panel", !driver.facts.watched("traffic"));
            driver.pinned("network", "network");
        });
        s(400, () => driver.click("moreNetworks"));
        s(100, () => driver.check("more networks opens the Hub",
            driver.did("spawn ryoku-shell hub open connections")));

        // ── notifications ───────────────────────────────────────────────
        s(100, () => driver.check("opens notifications", driver.pinned("notifications", "notifications")));
        s(400, () => driver.click("dnd"));
        s(100, () => {
            driver.check("do not disturb turns on", driver.did("dnd true") && driver.facts.dnd);
            driver.click("dnd");
            driver.mark();
            driver.click("note-1");
        });
        s(100, () => {
            driver.check("a row dismisses that notification", driver.did("dismiss 1")
                && driver.facts.notifications.length === 2);
            driver.mark();
            driver.click("clearAll");
        });
        s(100, () => driver.check("clear all clears", driver.did("clearAll")
            && driver.facts.notifications.length === 0 && driver.hover.open === "notifications"));

        // ── power ───────────────────────────────────────────────────────
        s(100, () => driver.check("opens power", driver.pinned("power", "power")));
        s(700, () => driver.hold("power-reboot"));
        s(300, () => driver.letGo("power-reboot"));
        s(1700, () => {
            driver.check("a short press does not restart", driver.quiet() && driver.hover.open === "power"
                && driver.item("power-reboot").progress === 0);
            driver.hold("power-reboot");
        });
        s(700, () => {
            driver.check("holding fills the tile", driver.item("power-reboot").progress > 0.25 && driver.quiet());
            driver.key(Qt.Key_Escape);
        });
        s(400, () => {
            driver.check("escape gives up and stays", driver.item("power-reboot").progress === 0
                && driver.hover.open === "power" && driver.quiet());
            driver.letGo("power-reboot");
            driver.hold("power-shutdown");
        });
        s(1600, () => {
            driver.check("a full hold shows the farewell first", driver.item("power-shutdown").done && driver.quiet());
            driver.letGo("power-shutdown");
        });
        s(900, () => {
            driver.check("then it shuts down", driver.did("session shutdown") && driver.hover.open === "");
            driver.pinned("power", "power");
        });
        s(700, () => {
            driver.key(Qt.Key_Right);
            driver.key(Qt.Key_Down);
            driver.check("arrows move", driver.desk.panelFrame.body.current === 3);
            input.keyPress(Qt.Key_Return);
        });
        s(200, () => input.keyRelease(Qt.Key_Return));
        s(500, () => {
            driver.check("tapping enter does nothing", driver.quiet());
            input.keyPress(Qt.Key_Return);
        });
        s(2300, () => {
            driver.check("holding enter restarts", driver.did("session reboot"));
            input.keyRelease(Qt.Key_Return);
            driver.pinned("power", "power");
        });
        s(700, () => driver.hold("power-logout"));
        s(1800, () => {
            driver.check("logging out is held too", driver.did("session logout"));
            driver.pinned("power", "power");
        });
        s(700, () => driver.click("power-lock"));
        s(200, () => {
            driver.check("lock runs at once", driver.did("session lock"));
            driver.pinned("power", "power");
        });
        s(700, () => driver.click("power-suspend"));
        s(200, () => driver.check("suspend runs at once", driver.did("session suspend")));
        s(100, () => { driver.pinned("power", "power"); });
        s(700, () => driver.hold("power-shutdown"));
        s(300, () => driver.hover.close());
        s(2200, () => driver.check("closing the panel gives up", driver.quiet()));

        // ── the way out ─────────────────────────────────────────────────
        s(100, () => driver.pinned("power", "power"));
        s(700, () => driver.hold("power-shutdown"));
        s(1600, () => {
            const frame = driver.desk.panelFrame;
            driver.check("full, not yet run", driver.item("power-shutdown").done && driver.quiet());
            driver.hover.close();
            driver.check("a closing panel is still drawn", frame.visible && frame.closing);
            driver.check("but takes no pointer or keys", !frame.enabled && driver.desk.panelMask.width === 0
                && !driver.bar.takesKeyboard);
            driver.check("and has let go of its sampling", (driver.facts.claims.uptime || 0) === 0);
        });
        s(1500, () => {
            const frame = driver.desk.panelFrame;
            driver.check("nothing runs once it is closed", driver.quiet());
            driver.check("then it is gone", !frame.visible && frame.body === null && frame.leaving === 0);
            driver.pinned("clock", "clock");
        });
        s(700, () => {
            driver.hover.close();
            driver.click("volume");
            const frame = driver.desk.panelFrame;
            driver.check("another panel can open while one leaves", frame.open && !frame.closing
                && frame.leaving === 0 && frame.body.objectName === "panel-sound");
        });
        s(900, () => {
            driver.check("and settles", driver.desk.panelFrame.shown === 1 && driver.desk.panelFrame.visible);
            driver.hover.close();
        });

        // ── phone ───────────────────────────────────────────────────────
        s(100, () => {
            driver.check("the bar shows the phone's battery", driver.item("phone").value === "82%");
            driver.check("opens the phone", driver.pinned("phone", "phone"));
        });
        s(600, () => {
            driver.check("names it", driver.item("phoneName").text.toLowerCase() === "example phone");
            driver.click("phone-ring");
            driver.click("phone-clipboard");
            driver.click("phonePing");
            driver.click("phoneDrop-1");
        });
        s(200, () => {
            driver.check("rings", driver.spawned("kdeconnect-cli --device aaa111 --ring"));
            driver.check("sends the clipboard", driver.spawned("kdeconnect-cli --device aaa111 --send-clipboard"));
            driver.check("pings", driver.spawned("kdeconnect-cli --device aaa111 --ping"));
            driver.check("dismisses a notification", driver.spawned(
                "busctl --user call org.kde.kdeconnect /modules/kdeconnect/devices/aaa111/notifications/1 "
                + "org.kde.kdeconnect.device.notifications.notification dismiss"));
            driver.mark();
            driver.click("phone-send");
        });
        s(600, () => {
            driver.check("a chosen file is sent, spaces and all", driver.hover.open === ""
                && driver.spawned("kdeconnect-cli --device aaa111 --share /tmp/a photo.jpg"));
            driver.pinned("phone", "phone");
        });
        s(600, () => {
            driver.check("says what is on its way", driver.facts.phoneSent === "a photo.jpg");
            driver.click("device-bbb222");
        });
        s(300, () => {
            driver.check("another device can be picked", driver.facts.phonePick === "bbb222");
            const data = driver.phoneData();
            data.current = "bbb222";
            data.notifications = [];
            data.devices.push({ id: "ddd444", name: "Tablet", paired: false, reachable: true, pairRequest: true });
            driver.write("../phone.json", data);
            driver.facts.phoneRefresh();
        });
        s(500, () => {
            driver.check("an unreachable device offers a search", driver.find(driver.desk, "phoneSearch") !== null
                && driver.find(driver.desk, "phone-ring") === null);
            driver.mark();
            driver.click("pairAccept");
        });
        s(200, () => {
            driver.check("a pairing request can be accepted", driver.spawned(
                "busctl --user call org.kde.kdeconnect /modules/kdeconnect/devices/ddd444 "
                + "org.kde.kdeconnect.device acceptPairing"));
            driver.write("../phone.json", { available: true, current: "", devices: [], notifications: [] });
            driver.facts.phoneRefresh();
        });
        s(500, () => driver.check("without a paired device the item leaves the bar",
            driver.find(driver.desk, "phone") === null && driver.hover.open === ""));

        // ── calendar ────────────────────────────────────────────────────
        s(100, () => {
            driver.facts.fixedNow = new Date(2026, 10, 27, 21, 40);
            driver.desk.look.lang = "en";
            driver.check("opens the calendar", driver.pinned("clock", "clock"));
        });
        s(1200, () => {
            driver.check("shows this month and the next holiday",
                driver.item("monthName").text.toLowerCase() === "november"
                && driver.item("nextHoliday").text.toLowerCase() === "natal");
            driver.click("monthNext");
        });
        s(600, () => {
            driver.check("the next month arrives", driver.item("monthName").text.toLowerCase() === "december"
                && driver.find(driver.desk, "day-2026-12-25") !== null);
            driver.key(Qt.Key_Left);
        });
        s(600, () => driver.key(Qt.Key_Left));
        s(600, () => {
            driver.check("arrows change the month", driver.item("monthName").text.toLowerCase() === "october");
            driver.click("monthToday");
        });
        s(600, () => driver.click("day-2026-11-30"));
        s(300, () => {
            driver.check("a day shows its events", driver.find(driver.desk, "event-1") !== null
                && driver.find(driver.desk, "event-2") !== null);
            driver.mark();
            driver.click("eventEntry");
        });
        s(400, () => {
            for (const c of "15:00 mercado")
                input.keyClick(c);
            driver.key(Qt.Key_Return);
        });
        s(300, () => {
            driver.check("typing adds an event to that day", driver.did("event add 2026-11-30 15:00 mercado"));
            driver.click("remove-1");
        });
        s(300, () => {
            driver.check("an event can be removed", driver.did("event remove 1")
                && driver.find(driver.desk, "event-1") === null);
            driver.click("eventEntry");
        });
        s(300, () => {
            input.keyClick("x");
            driver.key(Qt.Key_Escape);
        });
        s(200, () => {
            driver.check("escape first leaves the field", driver.hover.open === "clock"
                && driver.item("eventEntry").text === "");
            driver.key(Qt.Key_Escape);
        });
        s(200, () => {
            driver.check("then closes", driver.hover.open === "");
            driver.facts.fixedNow = null;
        });

        // ── window ──────────────────────────────────────────────────────
        s(100, () => driver.check("opens the window panel", driver.pinned("window", "window")));
        s(400, () => driver.click("closeWindow"));
        s(100, () => {
            driver.check("one press does not close the window", driver.quiet());
            driver.click("closeWindow");
        });
        s(200, () => {
            driver.check("a second press closes it", driver.did("closeWindow w1"));
            driver.pinned("window", "window");
        });
        s(400, () => driver.click("float"));
        s(100, () => {
            driver.check("float", driver.did("floatWindow w1"));
            driver.mark();
            driver.click("move");
        });
        s(200, () => driver.click("moveTo-3"));
        s(200, () => {
            driver.check("move sends the window to a workspace", driver.did("moveWindow w1 3"));
            driver.pinned("window", "window");
        });
        s(400, () => driver.click("fullscreen"));
        s(200, () => driver.check("full screen", driver.did("fullscreen true")));

        // ── workspaces ──────────────────────────────────────────────────
        s(100, () => { driver.hover.close(); driver.mark(); driver.click("workspace-3"); });
        s(200, () => {
            driver.check("a click switches workspace and pins nothing", driver.did("focusWorkspace 3")
                && !driver.hover.pinned);
            driver.mark();
            driver.wheel("workspaces", false);
        });
        s(200, () => {
            driver.check("the wheel steps to the next", driver.did("focusWorkspace 4"));
            driver.mark();
            driver.wheel("workspaces", true);
        });
        s(200, () => {
            driver.check("and back", driver.did("focusWorkspace 3"));
            driver.facts.focusWorkspace("2");
            driver.away();
        });
        s(500, () => driver.over("workspace-2"));
        s(500, () => {
            driver.check("resting on a workspace shows it", driver.hover.open === "workspace"
                && driver.desk.panelFrame.body.title.indexOf("02") >= 0);
            driver.mark();
            const mini = driver.item("mini-w2");
            input.mouseClick(mini, mini.width / 2, mini.height / 2);
        });
        s(200, () => driver.check("a miniature focuses its window", driver.did("focusWindow w2")));

        // ── launcher, settings, media ───────────────────────────────────
        s(100, () => { driver.hover.close(); driver.mark(); driver.click("launcher"); });
        s(200, () => {
            driver.check("the launcher button opens the launcher", driver.did("launcherOpen true")
                && driver.hover.open === "");
            driver.away();
        });
        s(300, () => driver.over("launcher"));
        s(600, () => {
            driver.check("resting on it shows the apps", driver.hover.open === "launcher"
                && driver.facts.topApps.length > 0);
            driver.mark();
            driver.click("openLauncher");
        });
        s(200, () => {
            driver.check("open the launcher toggles it", driver.did("launcherOpen false"));
            driver.away();
        });
        s(300, () => driver.over("launcher"));
        s(600, () => { driver.mark(); driver.click("app-" + driver.facts.topApps[0].id); });
        s(200, () => {
            driver.check("an app tile launches it", driver.noted().some(e => e.indexOf("act launch ") === 0));
            driver.check("usage is not read while closed", !driver.facts.watched("apps"));
            driver.check("the settings button follows the desktop entry",
                (driver.find(driver.desk, "settings") !== null) === driver.facts.hasSettings);
            driver.mark();
            if (driver.facts.hasSettings)
                driver.click("settings");
        });
        s(200, () => {
            if (driver.facts.hasSettings)
                driver.check("it opens Yu Settings", driver.did("launch yu-panda") && driver.hover.open === "");
            driver.hover.close();
            driver.mark();
            driver.click("mediaToggle");
        });
        s(200, () => {
            driver.check("the bar's pause button pauses without a panel", driver.did("playPause")
                && driver.hover.open === "");
            driver.click("mediaToggle");
            driver.check("opens media", driver.pinned("media", "mediaTitle"));
        });
        s(400, () => driver.click("previous"));
        s(100, () => driver.click("next"));
        s(100, () => {
            driver.check("previous and next", driver.did("previous") && driver.did("next"));
            driver.mark();
            const seek = driver.item("seek");
            const x = seek.inset + (seek.width - 2 * seek.inset) * 0.5;
            input.mousePress(seek, seek.width * 0.2, 12);
            input.mouseMove(seek, x, 12);
            driver.check("seeking waits for the release", driver.quiet());
            input.mouseRelease(seek, x, 12);
        });
        s(100, () => {
            driver.check("releasing seeks", driver.did("seek 119"));
            driver.mark();
            driver.wheel("mediaVolume", false);
        });
        s(100, () => driver.check("the media volume is the player's", driver.did("playerVolume 65")));

        // ── system and claims ───────────────────────────────────────────
        s(100, () => driver.check("opens system", driver.pinned("system", "stats")));
        s(1800, () => {
            driver.check("processes are measured while it is open", driver.facts.watched("processes")
                && driver.facts.processes.length === 3);
            driver.hover.close();
        });
        s(200, () => {
            driver.check("closing releases the claim", (driver.facts.claims.processes || 0) === 0);
            driver.check("and no panel claim is left", (driver.facts.claims.traffic || 0) === 0
                && (driver.facts.claims.apps || 0) === 0 && (driver.facts.claims.position || 0) === 1);
        });

        // ── options live ────────────────────────────────────────────────
        s(100, () => {
            const styles = {};
            styles[driver.style] = { format: "islands", workspaces: "b" };
            styles[driver.other] = { workspaces: "c" };
            driver.write("bar.json", { format: "full", workspaces: "a", styles: styles });
        });
        s(900, () => {
            driver.check("the style's own options apply live", driver.desk.options.format === "islands"
                && driver.desk.options.workspaces === "b");
            driver.check("islands reserve 52 px", driver.bar.exclusiveZone === 52);
            driver.check("input only on the islands", driver.desk.stripMask.width === 0
                && driver.desk.leftMask.width > 100 && driver.desk.centerMask.width > 100
                && driver.desk.mediaMask.width > 100 && driver.desk.statusMask.width > 100);
            driver.check("islands have no window title", driver.find(driver.desk, "window") === null);
            driver.write("style.json", { style: driver.other });
        });
        s(900, () => {
            driver.check("a style change applies live", driver.desk.look.style.id === driver.other);
            driver.check("with that style's options", driver.desk.options.format === "full"
                && driver.desk.options.workspaces === "c");
            driver.write("style.json", { style: driver.style });
        });
        s(900, () => driver.write("bar.json", { height: 60 }));
        s(900, () => {
            driver.check("a taller bar reserves its height", driver.bar.exclusiveZone === 60
                && driver.desk.stripMask.height === 60);
            driver.check("and still fills the screen's width", driver.desk.view.width === driver.desk.width
                && driver.desk.view.scale === 1);
            const music = driver.item("media"), clock = driver.item("clock");
            driver.check("music stays clear of the clock", music.mapToItem(driver.desk, 0, 0).x
                >= clock.mapToItem(driver.desk, clock.width, 0).x);
            driver.pinned("volume", "volume");
        });
        s(900, () => {
            const item = driver.item("volume"), panel = driver.desk.panelFrame;
            const middle = item.mapToItem(driver.desk, item.width / 2, 0).x;
            driver.check("its panel hangs below it", panel.y === 74
                && panel.x <= middle && panel.x + panel.width >= middle);
            driver.hover.close();
            driver.write("bar.json", { height: 40, format: "islands" });
        });
        s(900, () => {
            const view = driver.desk.view, mask = driver.desk.leftMask;
            driver.check("short islands reserve less", driver.bar.exclusiveZone === 44);
            driver.check("and take input where they are drawn", mask.height === view.leftCluster.height
                && mask.width > 60);
            driver.write("bar.json", { height: 28 });
        });
        s(900, () => {
            const view = driver.desk.view;
            driver.check("the shortest bar reserves 28 px", driver.bar.exclusiveZone === 28);
            driver.check("and every item fits inside it", ["launcher", "clock", "media", "stats", "volume", "power"]
                .every(n => driver.item(n).height <= 28));
            driver.write("bar.json", { showWorkspaces: false, clock: false, phone: false, bluetooth: false, network: false,
                volume: false, notifications: false, power: false });
        });
        s(900, () => {
            driver.check("the new switches hide their items", ["workspaces", "clock", "phone", "bluetooth", "network",
                "volume", "notifications", "power"].every(n => {
                    const found = driver.find(driver.desk, n);
                    return found === null || !found.visible;
                }));
            driver.write("bar.json", {});
        });
        s(900, () => {
            driver.pinned("media", "mediaTitle");
            driver.write("bar.json", { windowTitle: false, media: false, stats: false, weather: false,
                launcherButton: false, settingsButton: false });
        });
        s(900, () => {
            driver.check("hiding an item closes its panel", driver.hover.open === "");
            driver.check("every switch hides its item", ["window", "media", "stats", "launcher", "settings",
                "clockWeather"].every(n => driver.find(driver.desk, n) === null));
            driver.check("hidden items stop their sampling", !driver.facts.sampling && Sysinfo.owners.length === 0
                && (driver.facts.claims.position || 0) === 0);
            driver.write("bar.json", {});
        });

        // ── hidden bar, fullscreen ──────────────────────────────────────
        s(900, () => {
            driver.check("removing the file restores the defaults", driver.find(driver.desk, "stats") !== null
                && driver.facts.sampling);
            driver.pinned("system", "stats");
        });
        s(200, () => { StubWm.covered = true; });
        s(200, () => {
            driver.check("a fullscreen window closes the panel", driver.hover.open === "");
            driver.check("and stops every poll", !driver.facts.sampling && !driver.facts.watched("processes")
                && Sysinfo.owners.length === 0);
            StubWm.covered = false;
        });
        s(200, () => { ShellState.slice.barRevealed = false; });
        s(200, () => {
            driver.check("a hidden bar reserves nothing and takes no input", driver.bar.exclusiveZone === 0
                && driver.desk.stripMask.width === 0 && !driver.facts.sampling);
            ShellState.slice.barRevealed = true;
        });
        s(200, () => driver.check("it comes back", driver.bar.exclusiveZone === 48 && driver.facts.sampling));

        // ── a long title and ten workspaces ─────────────────────────────
        s(100, () => {
            StubWm.windows = StubWm.windows.map(w => Object.assign({}, w, {
                title: "a very long window title ".repeat(12) }));
            StubWm.focusedWindow = StubWm.windows[0];
            StubWm.workspaces = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(n => ({
                id: String(n), name: String(n), index: n, active: n === 2, occupied: n === 2,
                urgent: false, special: false, output: "TEST-1"
            }));
        });
        s(300, () => {
            const title = driver.item("window"), clock = driver.item("clock");
            driver.check("a long title stops before the clock", title.mapToItem(driver.desk, title.width, 0).x
                <= clock.mapToItem(driver.desk, 0, 0).x);
        });

        // ── a second monitor ────────────────────────────────────────────
        s(100, () => {
            StubWm.workspaces = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(n => ({
                id: String(n), name: String(n), index: n, active: n === 2 || n === 6, occupied: n === 2,
                urgent: false, special: false, output: n <= 5 ? "TEST-1" : "TEST-2"
            }));
        });
        s(300, () => {
            const two = driver.second.testData;
            driver.check("each monitor lists its own workspaces", driver.facts.workspaces.length === 5
                && two.workspaces.length === 5 && two.workspaces[0].id === "6");
            driver.check("and its own active one", driver.facts.activeWorkspace.id === "2"
                && two.activeWorkspace.id === "6");
            driver.check("the other monitor does not borrow the focused window", two.activeWindow === null);
            driver.mark();
            two.stepWorkspace(1);
            driver.check("stepping stays on that monitor", driver.did("focusWorkspace 7"));
            driver.pinned("clock", "clock");
            driver.check("a panel opens on one monitor only", driver.second.testDesk.controller.open === ""
                && driver.second.takesKeyboard === false);
            driver.second.testDesk.controller.click("power", null);
        });
        s(200, () => {
            driver.check("pinning on the other monitor closes this one", driver.hover.open === ""
                && driver.second.testDesk.controller.open === "power" && driver.second.takesKeyboard);
            driver.second.testDesk.controller.close();
            driver.hover.close();
        });
    }
}
