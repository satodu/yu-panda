// node --test dev/bar-lib.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, existsSync } from "node:fs";

const url = path => new URL("../" + path, import.meta.url);
const read = path => readFileSync(url(path), "utf8");
function load(path, names) {
    const src = read(path).replace(".pragma library", "");
    return new Function(src + "\nreturn {" + names.join(",") + "};")();
}
const bar = "package/qml/components/bar/yu-bar/";
const P = load(bar + "styles/prefs.js", ["parse", "effective", "bar", "BAR_DEFAULTS"]);
const H = load(bar + "lib/hover.js", ["initial", "enterItem", "leaveItem", "openElapsed", "enterPanel", "leavePanel",
    "closeElapsed", "click", "pin", "close", "remove", "openDelay", "confirm", "OPEN_DELAY", "SWITCH_DELAY"]);
const W = load(bar + "lib/workspaces.js", ["slots", "active", "neighbour", "glyph", "label", "miniature"]);
const F = load(bar + "lib/format.js", ["percent", "duration", "uptime", "ago", "decimal", "memory", "rate",
    "monthGrid", "weekdays", "dayAfter", "shortDayName", "push"]);
const S = load(bar + "lib/system.js", ["kib", "processes", "cores", "route", "counts", "mostUsed", "subtitle",
    "networks", "condition"]);
const D = load(bar + "lib/draw.js", ["segments", "ticks", "crystal", "stroke", "blob", "enso", "line", "circle", "ICONS"]);
const C = load(bar + "lib/strings.js", ["CATALOG"]).CATALOG;
const I = load(bar + "styles/i18n.js", ["tr"]);

// ── options: the contract with Yu Settings ─────────────────────────────
const options = (text, style) => P.bar(P.effective(P.parse(text), style));

test("the defaults of bar.json", () => {
    const { layout, ...rest } = options("", "galdr");
    assert.deepEqual(rest, { format: "full", height: 48, workspaces: "a", workspaceCount: 5, workspaceDot: true,
        windowTitle: true, windowWidth: "full", media: true, mediaWidth: "medium", stats: true, statsShow: "both",
        weather: true, battery: true, batteryPercent: true, batteryScope: "all", leftButton: "menu", settingsButton: true,
        showWorkspaces: true, clock: true, date: true, bluetooth: true, network: true, volume: true, volumePercent: true,
        notifications: true, power: true, phone: true, phoneBattery: true, tray: true, trayMax: 5, traySize: "medium",
        trayAlert: true, trayColor: "style" });
    assert.deepEqual(layout.hidden, []);
    assert.deepEqual(options("not json", "galdr"), options("", "galdr"));
});
const Cells = load(bar + "lib/battery.js", ["list"]);
const L = load(bar + "styles/prefs.js", ["bar", "barLayout", "barMove", "BAR_ITEMS", "BAR_LAYOUT"]);
test("the layout: from the old switches, then as saved", () => {
    const old = L.bar({ stats: false, leftButton: "none", trayMode: "arrow" });
    assert.deepEqual(old.layout.hidden, ["menu", "stats"]);
    assert.equal(old.trayMax, 0);
    const moved = L.barMove(L.bar({}).layout, "volume", "left", 1);
    assert.deepEqual(moved.left.slice(0, 3), ["menu", "volume", "battery"]);
    assert.equal(moved.right.includes("volume"), false);
    // a saved layout wins over the switches, and says what is shown
    const saved = L.bar({ volume: false, layout: moved });
    assert.equal(saved.volume, true);
    assert.deepEqual(saved.layout, moved);
    const gone = L.bar({ layout: L.barMove(moved, "menu", "hidden") });
    assert.equal(gone.leftButton, "none");
    // repeated and unknown ids go, a missing one joins its default zone
    const odd = L.bar({ layout: { left: ["power", "power", "what"], middle: [], right: [] } }).layout;
    assert.deepEqual(odd.left.slice(0, 1), ["power"]);
    assert.equal(odd.middle.includes("clock"), true);
    assert.equal([...odd.left, ...odd.middle, ...odd.right, ...odd.hidden].length, L.BAR_ITEMS.length);
});
test("batteries: the laptop first, then the weakest; silent devices stay out", () => {
    const found = Cells.list([
        { kind: "Mouse", name: "m", level: 0.52 }, { kind: "Keyboard", name: "k", level: 0.1 },
        { kind: "Battery", name: "lap", level: 0.8, laptop: true }, { kind: "Line Power", level: 1 },
        { kind: "Headset", name: "silent", level: 0 }, { kind: "Phone", name: "p", level: 0.5 },
        { kind: "Mouse", name: "gone", level: 0.5, present: false }]);
    assert.deepEqual(found.map(d => d.name), ["lap", "k", "m"]);
    assert.equal(found[1].low, true);
    assert.equal(found[2].percent, 52);
});
test("the left button is a menu, the launcher or nothing", () => {
    assert.equal(options(JSON.stringify({ leftButton: "launcher" }), "x").leftButton, "launcher");
    assert.equal(options(JSON.stringify({ leftButton: "start" }), "x").leftButton, "menu");
    // a button hidden before the menu existed stays hidden
    assert.equal(options(JSON.stringify({ launcherButton: false }), "x").leftButton, "none");
    assert.equal(options(JSON.stringify({ launcherButton: false, leftButton: "menu" }), "x").leftButton, "menu");
});
test("a style's value wins over the flat one", () => {
    const text = JSON.stringify({ format: "islands", media: false,
        styles: { galdr: { format: "full", workspaces: "c" } } });
    assert.equal(options(text, "galdr").format, "full");
    assert.equal(options(text, "galdr").workspaces, "c");
    assert.equal(options(text, "galdr").media, false);
    assert.equal(options(text, "shizuka").format, "islands");
    assert.equal(options(text, "shizuka").workspaces, "a");
});
test("the height is one of the offered steps", () => {
    for (const height of [28, 40, 56, 60])
        assert.equal(options(JSON.stringify({ height }), "x").height, height);
    for (const height of [12, 50, 200, "56", null])
        assert.equal(options(JSON.stringify({ height }), "x").height, 48);
});
test("unknown values fall back", () => {
    const out = options(JSON.stringify({ format: "round", workspaces: "z", stats: "no", weather: 0 }), "x");
    assert.equal(out.format, "full");
    assert.equal(out.workspaces, "a");
    assert.equal(out.stats, true);
    assert.equal(out.weather, true);
});

// ── hover panels ───────────────────────────────────────────────────────
test("resting opens after the delay, leaving closes after the delay", () => {
    let r = H.enterItem(H.initial(), "clock");
    assert.deepEqual([r.state.open, r.state.pending, r.openTimer], ["", "clock", "start"]);
    r = H.openElapsed(r.state);
    assert.equal(r.state.open, "clock");
    r = H.leaveItem(r.state, "clock");
    assert.equal(r.closeTimer, "start");
    assert.equal(r.state.open, "clock");
    assert.equal(H.closeElapsed(r.state).state.open, "");
});
test("leaving before the delay opens nothing", () => {
    const r = H.leaveItem(H.enterItem(H.initial(), "clock").state, "clock");
    assert.equal(r.openTimer, "stop");
    assert.equal(H.openElapsed(r.state).state.open, "");
});
test("moving onto the panel cancels the close", () => {
    let s = H.openElapsed(H.enterItem(H.initial(), "media").state).state;
    s = H.leaveItem(s, "media").state;
    const r = H.enterPanel(s);
    assert.equal(r.closeTimer, "stop");
    assert.equal(H.leavePanel(r.state).closeTimer, "start");
});
test("another item switches quickly", () => {
    const s = H.openElapsed(H.enterItem(H.initial(), "media").state).state;
    assert.equal(H.openDelay(H.initial()), H.OPEN_DELAY);
    assert.equal(H.openDelay(s), H.SWITCH_DELAY);
    assert.equal(H.openElapsed(H.enterItem(H.leaveItem(s, "media").state, "clock").state).state.open, "clock");
});
test("a click pins; hover and leave do not move a pinned panel", () => {
    const s = H.click(H.initial(), "sound").state;
    assert.deepEqual(s, { open: "sound", pinned: true, pending: "" });
    assert.deepEqual(H.enterItem(s, "clock").state, s);
    assert.deepEqual(H.leaveItem(s, "sound").state, s);
    assert.deepEqual(H.leavePanel(s).state, s);
    assert.deepEqual(H.closeElapsed(s).state, s);
    assert.equal(H.click(s, "clock").state.open, "clock");
    assert.equal(H.click(s, "sound").state.open, "");
    assert.equal(H.close().state.open, "");
});
test("clicking a hover panel pins it; pinning nothing does nothing", () => {
    const s = H.openElapsed(H.enterItem(H.initial(), "media").state).state;
    assert.equal(H.pin(s).state.pinned, true);
    assert.equal(H.pin(H.initial()).state.pinned, false);
});
test("a hidden item takes its panel with it", () => {
    const s = H.click(H.initial(), "media").state;
    assert.equal(H.remove(s, "media").state.open, "");
    assert.equal(H.remove(s, "clock").state.open, "media");
    assert.equal(H.remove(H.enterItem(H.initial(), "media").state, "media").state.pending, "");
});
test("destructive actions take two activations of the same one", () => {
    assert.deepEqual(H.confirm("", "lock", false), { armed: "", run: "lock" });
    assert.deepEqual(H.confirm("", "reboot", true), { armed: "reboot", run: "" });
    assert.deepEqual(H.confirm("reboot", "shutdown", true), { armed: "shutdown", run: "" });
    assert.deepEqual(H.confirm("reboot", "reboot", true), { armed: "", run: "reboot" });
});

// ── workspaces ─────────────────────────────────────────────────────────
const ws = (n, more) => Object.assign({ id: String(n), name: String(n), index: n, output: "A" }, more);

test("one monitor is padded to five", () => {
    const out = W.slots([ws(2, { active: true, occupied: true }), ws(7)], "A");
    assert.deepEqual(out.map(s => s.number), [1, 2, 3, 4, 5, 7]);
    assert.equal(W.active(out).number, 2);
    assert.equal(W.slots([], "").length, 5);
    // a chosen number of places: padded to it, and no empty one past it
    assert.equal(W.slots([], "", 3).length, 3);
    assert.equal(W.slots([], "", 9).length, 9);
});
test("two monitors each show their own, without padding", () => {
    const list = [1, 2, 3, 4, 5].map(n => ws(n)).concat([6, 7].map(n => ws(n, { output: "B" })));
    assert.deepEqual(W.slots(list, "B").map(s => s.number), [6, 7]);
    assert.deepEqual(W.slots(list, "A").map(s => s.number), [1, 2, 3, 4, 5]);
});
test("special workspaces are left out", () => {
    assert.equal(W.slots([ws(-98, { name: "special", special: true })], "A").length, 5);
});
test("the wheel wraps", () => {
    const list = W.slots([ws(5, { active: true })], "A");
    assert.equal(W.neighbour(list, 1).number, 1);
    assert.equal(W.neighbour(list, -1).number, 4);
    assert.equal(W.neighbour([], 1), null);
});
test("glyphs and labels", () => {
    assert.equal(W.glyph("kanji", { number: 2, name: "2" }), "二");
    assert.equal(W.glyph("runes", { number: 1, name: "1" }), "ᚠ");
    assert.equal(W.glyph("kanji", { number: 12, name: "12" }), "12");
    assert.equal(W.glyph("kanji", { number: 0, name: "web" }), "we");
    assert.equal(W.label({ number: 2 }), "02");
});
test("the miniature scales to the monitor and falls back to columns", () => {
    const screen = { x: 1920, y: 0, width: 1920, height: 1080 };
    const [a] = W.miniature([{ id: "a", x: 2880, y: 540, width: 960, height: 540 }], screen);
    assert.deepEqual([a.x, a.y, a.width, a.height], [0.5, 0.5, 0.5, 0.5]);
    const flat = W.miniature([{ id: "a" }, { id: "b" }], screen);
    assert.deepEqual(flat.map(w => [w.x, w.width]), [[0, 0.5], [0.5, 0.5]]);
});

// ── numbers and text ───────────────────────────────────────────────────
test("times and sizes", () => {
    assert.equal(F.duration(134), "2:14");
    assert.equal(F.duration(3723), "1:02:03");
    assert.equal(F.duration(-3), "0:00");
    assert.deepEqual(F.uptime(15130), { text: "up %1 h %2", args: [4, "12"] });
    assert.deepEqual(F.uptime(90000), { text: "up %1 d %2 h", args: [1, 1] });
    assert.deepEqual(F.ago(0, 720000), { text: "%1 min", args: [12] });
    assert.equal(F.ago(1000, 2000).text, "now");
    assert.equal(F.decimal(13.07, ","), "13,1");
    assert.equal(F.decimal(32, ",", true), "32");
    assert.equal(F.memory(2202010, "."), "2.1 GB");
    assert.equal(F.memory(194560, "."), "190 MB");
    assert.equal(F.rate(13002342, ","), "12,4 MB/s");
    assert.equal(F.rate(2048, "."), "2 KB/s");
    assert.equal(F.percent(1.7), 100);
    assert.equal(F.percent(NaN), 0);
});
test("the month grid", () => {
    const november = F.monthGrid(2026, 10, 0);
    assert.equal(november.length, 35);
    assert.equal(november[0], 1);
    assert.equal(november[29], 30);
    assert.equal(F.monthGrid(2026, 10, 1)[6], 1);
    assert.deepEqual(F.weekdays(1), [1, 2, 3, 4, 5, 6, 0]);
    assert.equal(F.dayAfter(new Date(2026, 10, 30, 23), 1).getDate(), 1);
    assert.equal(F.shortDayName("sex."), "sex");
    assert.equal(F.shortDayName("sexta-feira"), "sexta");
});
test("a history stays short", () => {
    assert.deepEqual(F.push([0.1, 0.2, 0.3], 2, 3), [0.2, 0.3, 1]);
});
test("processes come from the last frame, grouped, shared over the cores", () => {
    const frame = (cpu) => `  PID USER PR NI VIRT RES SHR S %CPU %MEM TIME+ COMMAND
  1 u 20 0 1g 1.0g 0 S ${cpu} 1.0 0:01.00 firefox
  2 u 20 0 1g 524288 0 S 10.0 1.0 0:01.00 firefox
  3 u 20 0 1g 2048 0 S 4.0 1.0 0:01.00 Web Content
  4 u 20 0 1g 2048 0 R 99.0 1.0 0:01.00 top
`;
    const out = S.processes(frame(900) + "\ntop - again\n" + frame(30), 4, 3);
    assert.deepEqual(out.map(p => p.name), ["firefox", "Web Content"]);
    assert.equal(out[0].cpu, 10);
    assert.equal(out[0].mem, 1048576 + 524288);
    assert.deepEqual(S.processes("", 4, 3), []);
    assert.equal(S.kib("840.0m"), 860160);
});
test("the fixture of the previews parses", () => {
    assert.deepEqual(S.processes(read("dev/fixtures/bar/top.txt"), 16, 3).map(p => p.name),
        ["firefox", "figcraft", "ghostty"]);
});
test("cores, route, usage", () => {
    assert.equal(S.cores("processor\t: 0\nx\nprocessor\t: 1\n"), 2);
    assert.equal(S.cores(""), 1);
    assert.deepEqual(S.route('[{"dev":"enp5s0","prefsrc":"192.168.0.20"}]'),
        { device: "enp5s0", address: "192.168.0.20" });
    assert.equal(S.route("junk").address, "");
    assert.deepEqual(S.counts("[1]"), {});
    const apps = [{ id: "a", name: "A" }, { id: "b", name: "B" }, { id: "c", name: "C" }];
    assert.deepEqual(S.mostUsed(apps, [{ a: 1, b: 2 }, { a: 5 }], 4).map(a => a.id), ["a", "b"]);
});
test("window subtitles lose the app name", () => {
    assert.equal(S.subtitle("app-launcher - FigCraft", "FigCraft"), "app-launcher");
    assert.equal(S.subtitle("Inbox — Mozilla Firefox", "Firefox"), "Inbox");
    assert.equal(S.subtitle("Ghostty", "Ghostty"), "");
    assert.equal(S.subtitle("a - b", "Kitty"), "a - b");
});
test("networks are unique, without the one in use, strongest first", () => {
    const out = S.networks([
        { ssid: "home", strength: 90 }, { ssid: "x", strength: 20, security: "WPA2" },
        { ssid: "x", strength: 70, security: "WPA2" }, { ssid: "open", strength: 80, security: "None" },
        { ssid: "kept", strength: 10, security: "WPA2", saved: true }, { ssid: "" }
    ], "home", 5);
    assert.deepEqual(out.map(n => n.ssid), ["open", "x", "kept"]);
    assert.deepEqual(out.map(n => n.needsPassword), [false, true, false]);
});
test("weather codes", () => {
    assert.deepEqual([0, 3, 45, 61, 75, 82, 95].map(S.condition),
        ["Clear", "Cloudy", "Fog", "Rain", "Snow", "Rain", "Thunder"]);
});

// ── drawing ────────────────────────────────────────────────────────────
test("shapes are valid path data", () => {
    const paths = [D.segments(366, 0, 200, 6, 10, 6, 3, 0), D.ticks(366, 60, 20, 4), D.crystal(10, 10, 16, 24).body,
        D.stroke(5, 200, 12, 8, 3, 2), D.blob(10, 10, 8, 3), D.enso(10, 10, 8, 0, 300, 2),
        D.line([0, 0.5, 1], 100, 40), D.circle(1, 1, 1)];
    for (const d of paths) {
        assert.match(d, /^M/);
        assert.doesNotMatch(d, /NaN|undefined|Infinity/);
    }
    assert.equal(D.segments(366, 10, 10, 0, 1, 6, 3, 0), "");
    assert.equal(D.stroke(10, 10, 0, 1, 1, 1), "");
    assert.equal(D.line([], 1, 1), "");
    assert.equal(D.blob(10, 10, 8, 3), D.blob(10, 10, 8, 3));
});

// ── the package ────────────────────────────────────────────────────────
function qmlFiles(dir) {
    return readdirSync(url(dir), { withFileTypes: true }).flatMap(entry =>
        entry.isDirectory() ? (["app", "styles"].includes(entry.name) ? [] : qmlFiles(dir + entry.name + "/"))
            : /\.(qml|js)$/.test(entry.name) ? [dir + entry.name] : []);
}
const sources = qmlFiles(bar).map(path => [path, read(path)]);

test("every translated string has a pt_BR entry", () => {
    const keys = new Set();
    for (const [, src] of sources)
        for (const call of src.matchAll(/\btr\(([^;{}]*?)(?:,\s*\[|\)\s*(?:[;\n,+:}\].)]|$))/g))
            for (const text of call[1].matchAll(/"((?:[^"\\]|\\.)*)"/g))
                keys.add(text[1]);
    // keys that reach tr() through a variable
    for (const code of [0, 3, 45, 61, 75, 95])
        keys.add(S.condition(code));
    for (const s of [30, 90000, 4000])
        keys.add(F.uptime(s).text);
    for (const s of [1, 120, 7200, 200000])
        keys.add(F.ago(0, s * 1000).text);
    assert.ok(keys.size > 80, "found " + keys.size);
    assert.deepEqual([...keys].filter(k => k && C.pt_BR[k] === undefined), []);
});
test("placeholders survive translation", () => {
    const marks = text => (text.match(/%\d/g) || []).sort();
    for (const [key, value] of Object.entries(C.pt_BR))
        assert.deepEqual(marks(value), marks(key), key);
    assert.equal(I.tr(C, "pt_BR", "Today"), "Hoje");
    assert.equal(I.tr(C, "pt_PT", "Today"), "Hoje");
    assert.equal(I.tr(C, "en", "%1 new", [3]), "3 new");
});
test("no literal colours in the QML", () => {
    for (const [path, src] of sources)
        if (path.endsWith(".qml") && !path.includes("/styles/"))
            assert.doesNotMatch(src, /"#[0-9a-fA-F]{3,8}"|\bcolor:\s*"(?!transparent)[a-z]+"/, path);
});

// ── the shell's services ───────────────────────────────────────────────
// The tests run over stand-ins, so check that everything the backend asks of a
// service exists in the shell on this machine, and in the stand-in.
const shipped = (process.env.XDG_CONFIG_HOME || process.env.HOME + "/.config") + "/quickshell/shell/services/";
const services = ["ShellState", "Weather", "Audio", "Network", "Sysinfo", "BluetoothPower",
    "BluetoothDiscovery", "BtLink", "Notifs", "Flags", "Session", "SessionActions", "AppLaunch", "Events",
    "Holidays", "Tray"];
const backend = read(bar + "Backend.qml");
const declares = (src, name) => new RegExp(
    `\\b(property\\s+(alias\\s+|list<\\w+>\\s+|[\\w.]+\\s+)${name}\\b|function\\s+${name}\\s*\\(|signal\\s+${name}\\b)`).test(src);

test("the shell has every service member the backend uses", { skip: !existsSync(shipped) }, () => {
    for (const service of services) {
        const members = new Set([...backend.matchAll(new RegExp(`\\b${service}\\.(\\w+)`, "g"))].map(m => m[1]));
        assert.ok(members.size > 0, service + " is not used");
        const real = readFileSync(shipped + service + ".qml", "utf8");
        const stub = read("dev/bar-stubs/shell/services/" + service + ".qml");
        for (const member of members) {
            assert.ok(declares(real, member), `shell ${service}.${member}`);
            assert.ok(declares(stub, member), `stand-in ${service}.${member}`);
        }
    }
});
const wm = "/usr/lib/qt6/qml/Ryoku/Ui/Singletons/Wm.qml";
test("the window manager facade has every member the backend uses", { skip: !existsSync(wm) }, () => {
    const real = readFileSync(wm, "utf8");
    const stub = read("dev/bar-stubs/shell/services/StubWm.qml");
    for (const [, member] of backend.matchAll(/\broot\.wm\.(\w+)/g)) {
        assert.ok(declares(real, member), "Wm." + member);
        assert.ok(declares(stub, member), "StubWm." + member);
    }
});

// ── calendar and phone ─────────────────────────────────────────────────
const K = load(bar + "lib/calendar.js", ["key", "week", "weeks", "between", "yearProgress", "nextHoliday",
    "monthHolidays"]);
const Ph = load(bar + "lib/phone.js", ["parse", "current", "paired", "pairRequest", "fileName", "validId", "empty"]);

test("a month in whole weeks with their numbers", () => {
    const november = K.weeks(2026, 10, 0);
    assert.equal(november.length, 5);
    assert.equal(november[0].days[0].key, "2026-11-01");
    assert.equal(november[0].number, 45);
    assert.deepEqual(november[4].days.slice(0, 3).map(d => [d.day, d.out]), [[29, false], [30, false], [1, true]]);
    assert.equal(K.weeks(2026, 7, 0).length, 6);
    assert.equal(K.weeks(2027, 1, 1).length, 4);
    assert.equal(K.week(new Date(2027, 0, 1, 12)), 53);
});
test("year progress and the next holiday", () => {
    assert.deepEqual(K.yearProgress(new Date(2026, 10, 29, 23, 59)), { day: 333, days: 365 });
    assert.equal(K.between("2026-11-29", "2026-12-25"), 26);
    const index = { "2026-12-25": [{ name: "Natal" }], "2026-11-20": [{ name: "Consciência Negra" }] };
    assert.deepEqual(K.nextHoliday(index, "2026-11-29"), { key: "2026-12-25", name: "Natal", days: 26 });
    assert.equal(K.nextHoliday(index, "2026-12-25"), null);
    assert.deepEqual(K.monthHolidays(index, 2026, 10), [{ day: 20, name: "Consciência Negra" }]);
});
test("the phone report is read safely", () => {
    assert.deepEqual(Ph.parse("garbage"), Ph.empty());
    const data = Ph.parse(read("dev/fixtures/bar/phone.json"));
    assert.equal(Ph.current(data).name, "Example Phone");
    assert.deepEqual(Ph.paired(data).map(d => d.id), ["aaa111", "ccc333", "bbb222"]);
    assert.equal(Ph.pairRequest(data), null);
    const odd = Ph.parse(JSON.stringify({ available: true, current: "../x",
        devices: [{ id: "../x", paired: true }, { id: "ok1", pairRequest: true }], notifications: [{ id: "a b" }] }));
    assert.deepEqual([odd.devices.length, odd.notifications.length, Ph.current(odd)], [1, 0, null]);
    assert.equal(Ph.pairRequest(odd).id, "ok1");
    assert.equal(Ph.fileName("file:///home/a/foto%20um.jpg"), "foto um.jpg");
});

// ── system tray ────────────────────────────────────────────────────────
const Y = load(bar + "lib/tray.js", ["name", "tip", "wants", "split", "find", "label", "rows", "step", "LIMIT"]);
const apps = n => Array.from({ length: n }, (_, i) => ({ service: "s" + i, status: "Active" }));

test("five apps on the bar, the rest behind the arrow", () => {
    assert.equal(Y.LIMIT, 5);
    assert.deepEqual([Y.split(apps(5), 5).inline.length, Y.split(apps(5), 5).hidden.length], [5, 0]);
    assert.deepEqual([Y.split(apps(8), 5).inline.length, Y.split(apps(8), 5).hidden.length], [5, 3]);
    assert.deepEqual([Y.split(apps(3), 0).inline.length, Y.split(apps(3), 0).hidden.length], [0, 3]);
    const asking = apps(7);
    asking[1].status = "NeedsAttention";
    assert.equal(Y.split(asking, 5).alert, false);
    assert.equal(Y.split(asking, 0).alert, true);
    asking[6].status = "NeedsAttention";
    assert.equal(Y.split(asking, 5).alert, true);
    assert.deepEqual(Y.split(null, 5).inline, []);
});
test("names and tips are readable", () => {
    assert.equal(Y.name({ id: "discord_status_icon_1", title: "" }), "Discord");
    assert.equal(Y.name({ id: "x", title: "Voxtype" }), "Voxtype");
    assert.deepEqual(Y.tip({ id: "slack", tooltip: { title: "18 <b>alerts</b>" } }), { title: "Slack", detail: "18 alerts" });
    assert.deepEqual(Y.tip({ title: "VPN", tooltip: { title: "VPN", description: "On" } }), { title: "VPN", detail: "On" });
});
test("a menu becomes rows, submenus in place", () => {
    const menu = { children: [{ type: "separator" }, { id: 1, label: "_Open" }, { type: "separator" }, { type: "separator" },
        { id: 2, label: "More", children: [{ id: 3, label: "a__b", toggleType: "checkmark", toggleState: 1 }] },
        { id: 4, label: "No", visible: false }, { id: 5, label: "Off", enabled: false }, { type: "separator" }] };
    const shut = Y.rows(menu, {});
    assert.deepEqual(shut.map(r => r.separator ? "-" : r.label), ["Open", "-", "More", "Off"]);
    const open = Y.rows(menu, { 2: true });
    assert.deepEqual([open[3].label, open[3].depth, open[3].checked], ["a_b", 1, true]);
    assert.equal(Y.step(shut, 0, 1), 2);
    assert.equal(Y.step(shut, 2, 1), 0);
    assert.equal(Y.step([], -1, 1), -1);
    assert.deepEqual(Y.rows(null, {}), []);
});
