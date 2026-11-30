.pragma library

// The words that describe a style's real options. `t` translates one English
// string (the window's Look.t), so the text follows the language.

function launcher(v, t) {
    const icons = { tiny: t("very small icons"), small: t("small icons"), medium: t("medium icons") };
    return [v.mode === "fullscreen" ? t("Fullscreen") : t("Centred"), icons[v.iconSize],
        v.image !== "" ? t("with image") : t("no image")].join(" · ");
}

// The launcher button is named only when it is there.
function dock(v, t) {
    return [v.floating ? t("Floating") : t("On the edge"), v.media ? t("with music") : t("no music"),
        v.decor ? t("with decorations") : t("no decorations")]
        .concat(v.launcherButton ? [t("with launcher button")] : []).join(" · ");
}

// `model` is the name of the workspace model in this style, already translated.
function bar(v, model, t) {
    const switches = [v.launcherButton, v.showWorkspaces, v.windowTitle, v.clock, v.date, v.weather, v.media,
        v.stats, v.phone, v.bluetooth, v.network, v.volume, v.notifications, v.settingsButton, v.power];
    const shown = switches.filter(on => on).length;
    return [v.format === "islands" ? t("Islands") : t("Full bar"), model,
        shown === switches.length ? t("all items") : t("%1 of %2 items", [shown, switches.length])].join(" · ");
}

// The last part of a path or file:// URL, readable.
function fileName(path) {
    const text = String(path || "");
    const name = text.slice(text.lastIndexOf("/") + 1);
    if (text.indexOf("file://") !== 0)
        return name;
    try {
        return decodeURIComponent(name);
    } catch (e) {
        return name;
    }
}
