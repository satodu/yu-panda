// node --test dev/app-i18n.test.mjs
//
// Every word a yu-panda part shows must be in that part's catalog. A key is
// found where it is written: as the first argument of t(...) or mark(...), in
// Translate.tr(Strings.CATALOG, I18n.lang, "..."), and in the category labels
// of the launcher.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, lstatSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, relative } from "node:path";

const root = fileURLToPath(new URL("..", import.meta.url));

function load(path, names) {
    const src = readFileSync(join(root, path), "utf8").replace(".pragma library", "");
    return new Function(src + "\nreturn {" + names.join(",") + "};")();
}

// Copies dev/sync-shared.sh keeps inside Yu Settings; their source is read as theirs
const synced = path => path.includes("yu-bar/app/")
    && (/\/(dockparts|launcherlib|launcherassets|styles)(\/|$)/.test(path)
        || /app\/(BaseLook|parts\/Surface|parts\/Poly|preview\/modules\/notifications\/NotificationCard)\.qml$/.test(path));

// QML and JS files of a part
function sources(dir) {
    const out = [];
    for (const name of readdirSync(join(root, dir))) {
        const path = join(dir, name);
        if (synced(path))
            continue;
        const stat = lstatSync(join(root, path));
        if (stat.isDirectory())
            out.push(...sources(path));
        else if (stat.isFile() && /\.(qml|js)$/.test(name) && name !== "strings.js")
            out.push(path);
    }
    return out;
}

const literal = '"((?:[^"\\\\\\n]|\\\\.)*)"';
const calls = [
    new RegExp("(?<![\\w$])(?:t|mark)\\(\\s*" + literal, "g"),
    new RegExp("Translate\\.tr\\(\\s*Strings\\.CATALOG\\s*,\\s*I18n\\.lang\\s*,\\s*" + literal, "g")
];
const withoutComments = text => text.replace(/^\s*\/\/.*$/gm, "").replace(/\/\*[\s\S]*?\*\//g, "");
const unquote = raw => JSON.parse('"' + raw.replace(/\\'/g, "'") + '"');

function used(dir) {
    const keys = new Map();
    for (const path of sources(dir)) {
        const text = withoutComments(readFileSync(join(root, path), "utf8"));
        for (const pattern of calls)
            for (const match of text.matchAll(pattern))
                keys.set(unquote(match[1]), relative(root, join(root, path)));
    }
    return keys;
}

const parts = [
    { dir: "package/qml/components/bar/yu-bar/app", strings: "package/qml/components/bar/yu-bar/app/strings.js", extra: [] },
    {
        dir: "package/qml/components/launcher/yu-launcher", strings: "package/qml/components/launcher/yu-launcher/lib/strings.js",
        extra: load("package/qml/components/launcher/yu-launcher/lib/search.js", ["CATEGORIES"]).CATEGORIES.map(c => c.label)
    },
    { dir: "package/qml/components/dock/yu-dock", strings: "package/qml/components/dock/yu-dock/lib/strings.js", extra: [] }
];

const holes = text => (text.match(/%\d/g) || []).sort().join();

for (const part of parts) {
    const { CATALOG } = load(part.strings, ["CATALOG"]);
    const keys = used(part.dir);
    for (const key of part.extra)
        keys.set(key, "category label");

    test(part.dir + ": every used key is in pt_BR", () => {
        assert.ok(keys.size > 0, "no keys found: the patterns no longer match");
        const missing = [...keys].filter(([key]) => CATALOG.pt_BR[key] === undefined || CATALOG.pt_BR[key] === "");
        assert.deepEqual(missing, []);
    });
    test(part.dir + ": no catalog keeps a key nothing uses", () => {
        for (const lang in CATALOG)
            assert.deepEqual(Object.keys(CATALOG[lang]).filter(key => !keys.has(key)), [], lang);
    });
    test(part.dir + ": placeholders match", () => {
        for (const lang in CATALOG)
            for (const [key, value] of Object.entries(CATALOG[lang]))
                assert.equal(holes(value), holes(key), lang + ": " + key);
    });
    test(part.dir + ": no Portuguese left in the code", () => {
        const found = [];
        for (const path of sources(part.dir)) {
            const text = withoutComments(readFileSync(join(root, path), "utf8"));
            for (const match of text.matchAll(new RegExp(literal, "g")))
                // accented Latin letters; kanji and runes are brand marks
                if (/[À-ÖØ-öø-ÿ]/.test(match[1]) && !keys.has(unquote(match[1])))
                    found.push(path + ": " + match[1]);
        }
        assert.deepEqual(found, []);
    });
}

test("the translator: English by default, base language as fallback", () => {
    const T = load("package/qml/components/bar/yu-bar/styles/i18n.js", ["tr"]);
    const catalog = { pt_BR: { "%1 results": "%1 resultados" } };
    assert.equal(T.tr(catalog, "en", "%1 results", [3]), "3 results");
    assert.equal(T.tr(catalog, "pt_BR", "%1 results", [3]), "3 resultados");
    assert.equal(T.tr(catalog, "pt_PT", "%1 results", [3]), "3 resultados");
    assert.equal(T.tr(catalog, "fr", "missing"), "missing");
});
