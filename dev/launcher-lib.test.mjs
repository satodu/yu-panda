// node --test dev/launcher-lib.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

function load(path, names) {
    const src = readFileSync(new URL("../" + path, import.meta.url), "utf8")
        .replace(".pragma library", "");
    return new Function(src + "\nreturn {" + names.join(",") + "};")();
}
const S = load("package/qml/components/launcher/yu-launcher/lib/search.js", ["rank", "counts", "matchRange", "highlight", "move", "rankFiles"]);
const C = load("package/qml/components/launcher/yu-launcher/lib/config.js", ["normalize", "imageUrl", "picture", "stepIconSize", "DEFAULTS"]);
const P = load("package/qml/components/bar/yu-bar/styles/prefs.js", ["parse", "stringify", "own", "effective", "change", "reset", "dock", "DOCK_KEYS",
    "bar", "BAR_KEYS", "BAR_DEFAULTS"]);
const W = load("package/qml/components/bar/yu-bar/app/summary.js", ["launcher", "dock", "bar", "fileName"]);
// the translator summary.js is given, for a language with no catalog
const t = (text, args) => (args || []).reduce((out, a, i) => out.split("%" + (i + 1)).join(String(a)), text);

const apps = [
    { id: "firefox", name: "Firefox", generic: "Web Browser", categories: ["Network"] },
    { id: "figcraft", name: "FigCraft", generic: "", categories: ["Graphics"] },
    { id: "ghostty", name: "Ghostty", generic: "Terminal", keywords: ["shell"], categories: ["System"] },
    { id: "videos", name: "Vídeos", generic: "", categories: ["Video"] }
];

test("rank orders by score, then usage, then name", () => {
    assert.deepEqual(S.rank(apps, "fi", "all", {}).map(a => a.id), ["figcraft", "firefox"]);
    assert.deepEqual(S.rank(apps, "fi", "all", { firefox: 3 }).map(a => a.id), ["firefox", "figcraft"]);
});
test("rank ignores accents and filters by category", () => {
    assert.deepEqual(S.rank(apps, "video", "all", {}).map(a => a.id), ["videos"]);
    assert.deepEqual(S.rank(apps, "", "media", {}).map(a => a.id), ["figcraft", "videos"]);
    assert.equal(S.counts(apps).system, 1);
});
test("highlight marks the match and escapes", () => {
    assert.equal(S.highlight("Firefox", "fi", "#fff"), "<font color=\"#fff\">Fi</font>refox");
    assert.equal(S.highlight("a<b", "zz"), "a&lt;b");
    assert.deepEqual(S.matchRange("Vídeos", "vid"), { start: 0, length: 3 });
});
test("move travels the grid and then the rows", () => {
    // 5 tiles in 4 columns, then 2 rows
    assert.equal(S.move(0, 0, 1, 5, 4, 7), 4);
    assert.equal(S.move(2, 0, 1, 5, 4, 7), 4);
    assert.equal(S.move(4, 0, 1, 5, 4, 7), 5);
    assert.equal(S.move(5, 0, -1, 5, 4, 7), 4);
    assert.equal(S.move(6, 0, 1, 5, 4, 7), 6);
    assert.equal(S.move(0, -1, 0, 5, 4, 7), 0);
    assert.equal(S.move(1, 0, 1, 3, 4, 3), 1);
});
test("files: leading match first, then the shallow ones", () => {
    assert.deepEqual(S.rankFiles(["/h/a/b/fig.md", "/h/config.h", "", "/h/fim.png"], "fi", 5),
        ["/h/fim.png", "/h/a/b/fig.md", "/h/config.h"]);
});
test("icon size: three names, stepping stops at the ends", () => {
    assert.equal(C.normalize('{"iconSize":"tiny"}').iconSize, "tiny");
    assert.equal(C.normalize('{"iconSize":"huge"}').iconSize, "medium");
    assert.equal(C.normalize('{"iconSize":3}').iconSize, "medium");
    assert.equal(C.stepIconSize("medium", 1), "medium");
    assert.equal(C.stepIconSize("small", -1), "tiny");
    assert.equal(C.stepIconSize("tiny", -1), "tiny");
    assert.equal(C.stepIconSize("tiny", 0), "medium");
});
test("config falls back on bad input", () => {
    assert.deepEqual(C.normalize("nonsense"), C.DEFAULTS);
    assert.equal(C.normalize('{"mode":"x","media":"yes"}').mode, "centered");
    assert.equal(C.normalize('{"media":"yes"}').media, true);
    assert.equal(C.imageUrl("/a b/c#.png"), "file:///a%20b/c%23.png");
    assert.equal(C.imageUrl("relative.png"), "");
    // "" is the style's own picture, "none" is no picture
    assert.equal(C.picture("", "file:///own.webp"), "file:///own.webp");
    assert.equal(C.picture("none", "file:///own.webp"), "");
    assert.equal(C.picture("/mine.png", "file:///own.webp"), "file:///mine.png");
});

// ── per-style options (styles/prefs.js) ─────────────────────────────────
const file = () => ({
    mode: "fullscreen", iconSize: "tiny", mystery: 7,
    styles: { galdr: { mode: "centered", extra: "x" } }
});

test("a style's own value wins, the flat keys are the fallback", () => {
    assert.deepEqual(P.effective(file(), "galdr"), { mode: "centered", iconSize: "tiny", mystery: 7, extra: "x" });
    assert.deepEqual(P.effective(file(), "shizuka"), { mode: "fullscreen", iconSize: "tiny", mystery: 7 });
    assert.equal(C.normalize(P.effective(file(), "galdr")).mode, "centered");
    assert.equal(C.normalize(P.effective(file(), "shizuka")).mode, "fullscreen");
});
test("an old flat file keeps working", () => {
    const old = P.parse('{"engine":"google","mode":"fullscreen"}');
    for (const style of ["oriental-brutalismo", "galdr", "shizuka"])
        assert.equal(C.normalize(P.effective(old, style)).engine, "google");
});
test("a value of the style can empty or turn off a flat one", () => {
    const data = { image: "/a.png", floating: true, styles: { galdr: { image: "", floating: false } } };
    assert.equal(P.effective(data, "galdr").image, "");
    assert.equal(P.dock(P.effective(data, "galdr")).floating, false);
    assert.equal(P.dock(P.effective(data, "shizuka")).floating, true);
});
test("change writes into one style only and keeps unknown keys", () => {
    const before = file();
    const after = P.change(before, "shizuka", { iconSize: "small" });
    assert.deepEqual(after.styles.shizuka, { iconSize: "small" });
    assert.deepEqual(after.styles.galdr, before.styles.galdr);
    assert.equal(after.iconSize, "tiny");
    assert.equal(after.mystery, 7);
    assert.deepEqual(P.change(before, "galdr", { mode: "fullscreen" }).styles.galdr, { mode: "fullscreen", extra: "x" });
    assert.deepEqual(before, file());
});
test("reset clears the style's own known values only", () => {
    const after = P.reset(file(), "galdr", Object.keys(C.DEFAULTS));
    assert.deepEqual(after.styles.galdr, { extra: "x" });
    assert.equal(after.mode, "fullscreen");
    const clean = P.reset({ mode: "x", styles: { galdr: { mode: "centered" } } }, "galdr", ["mode"]);
    assert.deepEqual(clean, { mode: "x" });
    assert.deepEqual(P.reset({ mode: "x" }, "galdr", ["mode"]), { mode: "x" });
    const two = P.reset(P.change(file(), "shizuka", { mode: "centered" }), "shizuka", ["mode"]);
    assert.deepEqual(two, file());
});
test("bad files and bad style blocks do no harm", () => {
    for (const text of ["", "nonsense", "[1]", "3", "null"])
        assert.deepEqual(P.parse(text), {});
    for (const styles of [5, [], null, "x", { galdr: 3 }, { galdr: [] }]) {
        assert.deepEqual(P.effective({ media: true, styles }, "galdr"), { media: true });
        assert.deepEqual(P.change({ styles }, "galdr", { media: true }).styles.galdr, { media: true });
    }
    assert.deepEqual(JSON.parse(P.stringify(file())), file());
});
test("dock defaults", () => {
    assert.deepEqual(P.dock({}), { floating: false, media: false, decor: true, launcherButton: false });
    assert.deepEqual(P.dock({ floating: "yes", media: 1, decor: 0, launcherButton: "true" }),
        { floating: false, media: false, decor: true, launcherButton: false });
    assert.deepEqual(P.dock({ floating: true, media: true, decor: false, launcherButton: true }),
        { floating: true, media: true, decor: false, launcherButton: true });
    assert.deepEqual(P.DOCK_KEYS, Object.keys(P.dock({})));
});
test("bar options: the shared contract with the top bar", () => {
    const { layout, ...defaults } = P.bar({});
    assert.deepEqual(P.BAR_DEFAULTS, defaults);
    assert.deepEqual(P.BAR_KEYS, Object.keys(defaults).concat(["layout"]));
    assert.deepEqual(layout, { left: ["menu", "battery", "workspaces", "window"], middle: ["clock", "media"],
        right: ["stats", "tray", "phone", "bluetooth", "network", "volume", "notifications", "settings", "power"],
        hidden: [] });
    assert.deepEqual(P.bar({ format: "x", workspaces: "d", media: "no", stats: 0, trayMax: "9", mystery: 1 }),
        P.bar({}));
    assert.equal(P.bar({ trayMax: 99 }).trayMax, 10);
    const set = P.bar({ format: "islands", workspaces: "c", windowTitle: false, settingsButton: false });
    assert.equal(set.format, "islands");
    assert.equal(set.workspaces, "c");
    assert.equal(set.windowTitle, false);
    assert.equal(set.settingsButton, false);
    assert.equal(set.leftButton, "menu");
});
test("bar options are per style, like the launcher's", () => {
    const data = { format: "islands", styles: { galdr: { workspaces: "b" } } };
    assert.deepEqual([P.bar(P.effective(data, "galdr")).format, P.bar(P.effective(data, "galdr")).workspaces], ["islands", "b"]);
    assert.equal(P.bar(P.effective(data, "shizuka")).workspaces, "a");
    assert.deepEqual(P.reset(data, "galdr", P.BAR_KEYS), { format: "islands" });
});
test("summary words describe the real options", () => {
    assert.equal(W.launcher(C.normalize("{}"), t), "Centred · medium icons · with image");
    assert.equal(W.launcher(C.normalize('{"mode":"fullscreen","iconSize":"tiny","image":"/a.png"}'), t),
        "Fullscreen · very small icons · with image");
    assert.equal(W.dock(P.dock({}), t), "On the edge · no music · with decorations");
    assert.equal(W.dock(P.dock({ floating: true, launcherButton: true }), t),
        "Floating · no music · with decorations · with launcher button");
    assert.equal(W.bar(P.bar({}), "Red plate", t), "Full bar · Red plate · all items");
    assert.equal(W.bar(P.bar({ format: "islands", media: false, weather: false }), "Crystals", t),
        "Islands · Crystals · 14 of 15 items");
    assert.equal(W.fileName("file:///a/b%20c.png"), "b c.png");
    assert.equal(W.fileName("/a/100%.png"), "100%.png");
    assert.equal(W.fileName("file:///a/100%.png"), "100%.png");
});
