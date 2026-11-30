import QtQuick
import QtTest
import Quickshell
import shell.services
import "card"

// Driven by dev/notification-e2e.sh: the design as the shell's host would use
// it, one card with actions and one without.
ShellRoot {
    id: shell
    property var log: []
    property int failures: 0
    function check(name, ok) {
        console.log("E2E", ok ? "ok  " : "FAIL", name);
        if (!ok)
            shell.failures++;
    }
    function sample(id, actions) {
        const made = actions.map(a => ({ identifier: a[0], text: a[1],
            invoke: () => shell.log.push("invoke " + a[0]) }));
        return { id: id, appName: "Mensagens", appIcon: "", desktopEntry: "", image: "/nowhere/photo.png",
            summary: "Mãe", body: "Chega que horas? O jantar fica pronto às oito.", urgency: 1,
            actions: made, expireTimeout: 5000, hints: {} };
    }
    function find(item, test) {
        if (item.visible && test(item))
            return item;
        for (let i = 0; i < item.children.length; i++) {
            const found = shell.find(item.children[i], test);
            if (found)
                return found;
        }
        return null;
    }
    function took(line) { return Notifs.calls.indexOf(line) >= 0; }

    FloatingWindow {
        implicitWidth: 480
        implicitHeight: 520
        Rectangle {
            id: canvas
            width: 480
            height: 520
            color: "transparent"
            Column {
                x: 40; y: 30; spacing: 24
                Card {
                    id: first
                    width: 400
                    lifespanMs: 6000
                    notification: shell.sample(1, [["default", "Open"], ["reply", "Responder"], ["read", "Lida"]])
                }
                Card {
                    id: second
                    width: 400
                    showImages: false
                    notification: shell.sample(2, [])
                }
            }
        }
        TestCase { id: input; name: "e2e"; when: false }
    }

    Timer {
        interval: 1500
        running: true
        onTriggered: {
            const face = shell.find(first, i => i.objectName === "face");
            const plain = shell.find(second, i => i.objectName === "face");
            shell.check("loads with a height", first.implicitHeight > 80 && second.implicitHeight > 60);
            shell.check("takes the host's width", face.width === 400);
            shell.check("the host owns arrival", face.reveal === 1 && !face.wantsReveal);
            shell.check("counts down only with a lifespan", face.countingDown && !plain.countingDown);
            shell.check("images follow the host's choice", face.imageSource !== "" && plain.imageSource === "");
            input.mouseMove(first, 200, 60);
            const more = shell.find(first, i => i.glyph === "expand_more");
            shell.check("actions wait behind the expand button", more !== null);
            input.mouseClick(more, more.width / 2, more.height / 2);
            later.start();
        }
    }
    Timer {
        id: later
        interval: 900
        onTriggered: {
            const face = shell.find(first, i => i.objectName === "face");
            const action = shell.find(first, i => i.modelData !== undefined && i.modelData.identifier === "reply");
            input.mouseClick(action, action.width / 2, action.height / 2);
            shell.check("an action runs and dismisses", shell.log.join() === "invoke reply" && shell.took("dismiss 1"));
            shell.log = [];
            Notifs.calls = [];
            const cross = shell.find(first, i => i.glyph === "close");
            input.mouseClick(cross, cross.width / 2, cross.height / 2);
            shell.check("close dismisses without invoking", shell.log.length === 0 && shell.took("dismiss 1"));
            Notifs.calls = [];
            input.mouseClick(first, 200, face.implicitHeight * 0.45);
            shell.check("the body runs the default action", shell.log.join() === "invoke default" && shell.took("dismiss 1"));
            shell.check("never touches the host's timers", !Notifs.calls.some(c => /pause|resume/.test(c)));
            canvas.grabToImage(result => {
                result.saveToFile(Quickshell.env("YU_OUT") + "/" + Quickshell.env("YU_STYLE") + ".png");
                console.log("E2E done", shell.failures);
                Qt.quit();
            });
        }
    }
}
