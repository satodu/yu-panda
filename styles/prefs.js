.pragma library

// Per-style settings, shared by the Yu Settings app, the launcher, the dock and
// the top bar. The file (~/.config/yu-panda/launcher.json, dock.json or
// bar.json) is
//   {"mode": "centered", "styles": {"galdr": {"mode": "fullscreen"}}}
// A style's own value wins. The flat top-level keys are the fallback for every
// style, so a file written before options were per style keeps working. Keys
// nobody knows are preserved.

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

// The file text as an object; {} for a missing file or bad JSON.
function parse(text) {
    try {
        const data = JSON.parse(String(text || ""));
        return isObject(data) ? data : {};
    } catch (e) {
        return {};
    }
}

function stringify(data) {
    return JSON.stringify(data, null, 4) + "\n";
}

// What one style has set for itself.
function own(data, style) {
    const all = isObject(data) && isObject(data.styles) ? data.styles : {};
    return isObject(all[style]) ? all[style] : {};
}

// The values in force for a style: its own over the flat ones.
function effective(data, style) {
    const out = Object.assign({}, data, own(data, style));
    delete out.styles;
    return out;
}

function withStyle(data, style, values) {
    const out = Object.assign({}, data);
    const all = Object.assign({}, isObject(out.styles) ? out.styles : {});
    if (Object.keys(values).length > 0)
        all[style] = values;
    else
        delete all[style];
    if (Object.keys(all).length > 0)
        out.styles = all;
    else
        delete out.styles;
    return out;
}

// A copy of the file with the changes written into that style only.
function change(data, style, changes) {
    return withStyle(data, style, Object.assign({}, own(data, style), changes));
}

// A copy of the file without that style's own values of the given keys, so the
// fallback applies again. Other keys of the style are kept.
function reset(data, style, keys) {
    const values = Object.assign({}, own(data, style));
    for (let i = 0; i < keys.length; i++)
        delete values[keys[i]];
    return withStyle(data, style, values);
}

var DOCK_KEYS = ["floating", "media", "decor", "launcherButton"];

// "floating", "media" and "launcherButton" need true; "decor" is off only when
// false.
function dock(values) {
    return {
        floating: values.floating === true,
        media: values.media === true,
        decor: values.decor !== false,
        launcherButton: values.launcherButton === true
    };
}

// The top bar's options (~/.config/yu-panda/bar.json) and their defaults.
var BAR_DEFAULTS = {
    format: "full",         // one of BAR_FORMATS
    height: 48,             // the full bar's height in px, one of BAR_HEIGHTS
    workspaces: "a",        // one of BAR_WORKSPACES: the style's workspace model
    windowTitle: true,
    media: true,
    stats: true,            // CPU and memory
    weather: true,
    launcherButton: true,   // button on the bar that opens the launcher
    settingsButton: true,   // button on the bar that opens Yu Settings
    showWorkspaces: true,
    clock: true,
    date: true,             // day and date beside the time
    bluetooth: true,
    network: true,
    volume: true,
    notifications: true,
    power: true,
    phone: true             // KDE Connect: battery and notifications
};
var BAR_FORMATS = ["full", "islands"];
var BAR_WORKSPACES = ["a", "b", "c"];
var BAR_HEIGHTS = [28, 32, 36, 40, 44, 48, 52, 56, 60];
var BAR_KEYS = Object.keys(BAR_DEFAULTS);

// A switch is off only when false; an unknown format, model or height is the
// default.
function bar(values) {
    const out = {};
    for (const key in BAR_DEFAULTS)
        out[key] = typeof values[key] === typeof BAR_DEFAULTS[key] ? values[key] : BAR_DEFAULTS[key];
    if (BAR_FORMATS.indexOf(out.format) < 0)
        out.format = BAR_DEFAULTS.format;
    if (BAR_WORKSPACES.indexOf(out.workspaces) < 0)
        out.workspaces = BAR_DEFAULTS.workspaces;
    if (BAR_HEIGHTS.indexOf(out.height) < 0)
        out.height = BAR_DEFAULTS.height;
    return out;
}
