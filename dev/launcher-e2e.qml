import QtQuick
import QtTest
import Quickshell
import Quickshell.Io

// Injected by dev/launcher-e2e.sh into the launcher window: types and presses
// keys the way a user would, and prints what the launcher did. Whatever arrives
// in its own time (the app list, the file search) is waited for, not timed.
Item {
    id: driver

    property var launcher
    property var session
    property var prefs

    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") + "/yu-panda"
    // the style and layout this run starts with, from the temporary settings
    readonly property string style: Quickshell.env("YU_STYLE")
    readonly property string mode: Quickshell.env("YU_MODE")
    readonly property string other: driver.style === "galdr" ? "shizuka" : "galdr"
    readonly property string otherMode: driver.mode === "fullscreen" ? "centered" : "fullscreen"

    TestCase { id: input; name: "e2e"; when: false }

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

    property int failures: 0
    function check(name, ok) {
        console.log("E2E", ok ? "ok  " : "FAIL", name);
        if (!ok)
            driver.failures++;
    }
    function type(text) {
        for (const c of text)
            input.keyClick(c);
    }
    // Ryoku's language, in the temporary shell.json. The counter makes each call
    // a change: Ryoku's I18n can trail one change behind.
    property int writes: 0
    function speak(lang) { driver.write("../ryoku/shell.json", { language: lang, n: ++driver.writes }); }

    // runs `then` once `ready` is true, or after eight seconds anyway: the check
    // that follows is what fails
    property var ready: null
    property var then: null
    property int waited: 0
    function when(ready, then) {
        driver.ready = ready;
        driver.then = then;
        driver.waited = 0;
        poll.start();
    }
    Timer {
        id: poll
        interval: 100
        repeat: true
        onTriggered: {
            driver.waited += poll.interval;
            if (!driver.ready() && driver.waited < 8000)
                return;
            poll.stop();
            driver.then();
        }
    }

    Component.onCompleted: driver.when(() => driver.session.total > 0 && driver.prefs.styleId === driver.style, () => first.start())
    Timer {
        id: first
        // past the longest entrance, so the keys reach the field
        interval: 1500
        onTriggered: {
            driver.check("lists apps on open", driver.session.total > 0);
            driver.check("reads the active style", driver.prefs.styleId === driver.style);
            driver.check("the style's own layout wins over the flat one", driver.prefs.value.mode === driver.mode);
            driver.check("flat keys fill the rest", driver.prefs.value.engine === "google");
            if (driver.mode === "fullscreen") {
                const stage = driver.launcher.stageObject, sheet = stage.layout;
                driver.check("the sheet stands as the screen does", sheet.portrait === (stage.height > stage.width));
                // scaled to one side, it must reach the other too
                const scale = Math.min(stage.width / sheet.implicitWidth, stage.height / sheet.implicitHeight);
                driver.check("and fills it", sheet.implicitWidth * scale > stage.width - 2
                    && sheet.implicitHeight * scale > stage.height - 2);
            }
            driver.type("fi");
            driver.check("typing filters: query is fi", driver.session.query === "fi");
            driver.check("search has results", driver.session.apps.length > 0);
            input.keyClick(Qt.Key_Down);
            driver.check("arrow moves the selection", driver.session.selected > 0);
            input.keyClick(Qt.Key_Backspace);
            input.keyClick(Qt.Key_Backspace);
            driver.check("backspace clears", driver.session.query === "");
            const columns = driver.session.columns;
            input.keyClick(Qt.Key_Minus, Qt.ControlModifier);
            driver.check("ctrl minus shrinks the icons", driver.prefs.iconSize === "small");
            input.keyClick(Qt.Key_Minus, Qt.ControlModifier);
            input.keyClick(Qt.Key_Minus, Qt.ControlModifier);
            driver.check("tiny is the smallest", driver.prefs.iconSize === "tiny");
            driver.check("smaller icons keep or add columns", driver.session.columns >= columns);
            input.keyClick(Qt.Key_Plus, Qt.ControlModifier);
            input.keyClick(Qt.Key_Plus, Qt.ControlModifier);
            input.keyClick(Qt.Key_Plus, Qt.ControlModifier);
            driver.check("medium is the largest", driver.prefs.iconSize === "medium");
            input.keyClick(Qt.Key_Minus, Qt.ControlModifier);
            input.keyClick(Qt.Key_0, Qt.ControlModifier);
            driver.check("ctrl zero restores medium", driver.prefs.iconSize === "medium");
            driver.check("resizing types nothing", driver.session.query === "");
            input.keyClick(Qt.Key_Minus, Qt.ControlModifier);
            input.keyClick(Qt.Key_Tab);
            driver.check("tab changes category", driver.session.category === "dev");
            input.keyClick(Qt.Key_Backtab, Qt.ShiftModifier);
            driver.type("fi");
            driver.when(() => driver.session.files.length > 0, () => later.start());
        }
    }
    Timer {
        id: later
        interval: 500
        onTriggered: {
            const saved = driver.read("launcher.json");
            driver.check("icon size is saved in the active style", saved.styles[driver.style].iconSize === "small");
            driver.check("its other values stay", saved.styles[driver.style].mode === driver.mode);
            driver.check("flat keys and unknown keys stay", saved.iconSize === "medium" && saved.mode === driver.otherMode && saved.mystery === 7);
            driver.check("other styles stay", saved.styles[driver.other].iconSize === "tiny");
            driver.check("file results arrive", driver.session.files.length > 0);
            driver.check("English: the web search line", driver.session.web[0].title === "Search the web for “fi”"
                && driver.session.web[0].subtitle === "Default browser");
            driver.speak("pt_BR");
            spoken.start();
        }
    }
    Timer {
        id: spoken
        interval: 600
        onTriggered: {
            driver.speak("pt_BR");
            driver.when(() => driver.session.web[0].subtitle === "Navegador padrão", () => translated.start());
        }
    }
    Timer {
        id: translated
        interval: 100
        onTriggered: {
            driver.check("a language change applies live", driver.session.web[0].title === "Buscar “fi” na web"
                && driver.session.web[0].subtitle === "Navegador padrão");
            input.keyClick(Qt.Key_Return);
            driver.check("enter opens and starts closing", driver.launcher.openRequested === false);
            again.start();
        }
    }
    Timer {
        id: again
        interval: 1000
        onTriggered: {
            driver.check("closed after the animation", driver.launcher.shown === false);
            driver.launcher.show("");
            driver.check("reopens empty", driver.launcher.shown && driver.session.query === "");
            driver.write("style.json", { style: driver.other });
            switched.start();
        }
    }
    Timer {
        id: switched
        interval: 900
        onTriggered: {
            driver.check("a style change applies live", driver.prefs.styleId === driver.other);
            driver.check("the other style has its own values", driver.prefs.iconSize === "tiny");
            driver.check("and the flat layout", driver.prefs.value.mode === driver.otherMode);
            input.keyClick(Qt.Key_Plus, Qt.ControlModifier);
            resized.start();
        }
    }
    Timer {
        id: resized
        interval: 900
        onTriggered: {
            const saved = driver.read("launcher.json");
            driver.check("resizing now writes the new style", saved.styles[driver.other].iconSize === "small");
            driver.check("the first style is untouched", saved.styles[driver.style].iconSize === "small" && saved.styles[driver.style].mode === driver.mode);
            saved.styles[driver.other].mode = driver.mode;
            driver.write("launcher.json", saved);
            edited.start();
        }
    }
    Timer {
        id: edited
        interval: 900
        onTriggered: {
            driver.check("an edit applies live", driver.prefs.value.mode === driver.mode);
            console.log("E2E click");
            Qt.quit();
        }
    }
}
