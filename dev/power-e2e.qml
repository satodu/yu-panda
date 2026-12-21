import QtQuick
import QtTest
import Quickshell
import shell.services
import "power"
import "power/shared"

// Driven by dev/power-e2e.sh: the power controller opened, driven and closed the
// way the shell's power host does it, with the slip in a window off screen. The
// window itself needs a layer shell, so the slip is wired here the way Panel.qml
// wires it. SessionActions and ShellState are stubs that only note the call
// (Act.entries); nothing real runs.
ShellRoot {
    id: shell
    property int failures: 0
    function check(name, ok) {
        console.log("E2E", ok ? "ok  " : "FAIL", name);
        if (!ok)
            shell.failures++;
    }
    function sel() { return power.stateDump().selectedIndex; }
    function asked(line) { return Act.entries.indexOf(line) >= 0; }
    function shot(name) {
        canvas.grabToImage(result => {
            const lang = Quickshell.env("YU_LANG") === "pt_BR" ? "-pt" : "";
            result.saveToFile(Quickshell.env("YU_OUT") + "/" + Quickshell.env("YU_STYLE") + "-" + name + lang + ".png");
        });
    }

    TestCase { id: input; name: "power"; when: false }
    Look { id: look }
    Power { id: power }

    FloatingWindow {
        id: stage
        visible: false
        implicitWidth: 760
        implicitHeight: 300
        Rectangle {
            id: canvas
            width: 760
            height: 300
            color: "transparent"
            Slip {
                id: sheet
                objectName: "powerSlip"
                width: 760
                height: 300
                look: look
                actions: power.actions
                selected: power.selected
                reveal: 1
                live: stage.visible
                onDismiss: power.hide()
                onStep: d => power.step(d)
                onRun: index => power.run(index)
                onHover: index => power.selected = index
            }
        }
    }

    property var steps: [
        { wait: 1200, go: () => {
            shell.check("starts closed", power.stateDump().open === false && power.shown === false);
            shell.check("asks the five actions in order", power.actions.map(a => a.id).join(",")
                === "lock,logout,suspend,reboot,shutdown");
            shell.check("labels are the catalog's", power.actions.map(a => a.label).join("|")
                === (Quickshell.env("YU_LANG") === "pt_BR" ? "Bloquear|Sair|Suspender|Reiniciar|Desligar"
                    : "Lock|Log out|Suspend|Restart|Shut down"));
            stage.visible = true;
        } },
        { wait: 700, go: () => power.show("DP-1") },
        { wait: 300, go: () => {
            shell.check("opens on the named monitor, first action chosen", JSON.stringify(power.stateDump())
                === JSON.stringify({ open: true, monitor: "DP-1", selectedIndex: 0 }));
            shell.check("the slip takes the keys", sheet.live === true);
        } },
        { wait: 150, go: () => input.keyClick(Qt.Key_Right) },
        { wait: 150, go: () => shell.check("right arrow moves on", shell.sel() === 1) },
        { wait: 150, go: () => { input.keyClick(Qt.Key_Left); input.keyClick(Qt.Key_Left); } },
        { wait: 150, go: () => shell.check("left arrow wraps to the last", shell.sel() === 4) },
        { wait: 150, go: () => input.keyClick(Qt.Key_Tab) },
        { wait: 150, go: () => shell.check("tab wraps to the first", shell.sel() === 0) },
        { wait: 150, go: () => input.keyClick(Qt.Key_Backtab) },
        { wait: 150, go: () => shell.check("shift-tab wraps back", shell.sel() === 4) },
        { wait: 150, go: () => input.keyClick(Qt.Key_Up) },
        { wait: 150, go: () => shell.check("up arrow moves back", shell.sel() === 3) },
        { wait: 150, go: () => input.keyClick(Qt.Key_Escape) },
        { wait: 700, go: () => shell.check("escape closes, the window goes, and runs nothing", power.stateDump().open === false
                && power.shown === false && Act.entries.length === 0) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 150, go: () => input.keyClick(Qt.Key_Return) },
        { wait: 500, go: () => shell.check("lock runs at once through SessionActions", shell.asked("act session lock")
                && power.stateDump().open === false) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 150, go: () => { input.keyClick(Qt.Key_Right); input.keyClick(Qt.Key_Right); } },
        { wait: 150, go: () => input.keyClick(Qt.Key_Enter) },
        { wait: 500, go: () => shell.check("suspend runs at once through SessionActions", shell.asked("act session suspend")) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 150, go: () => input.keyClick(Qt.Key_Right) },
        { wait: 150, go: () => input.keyClick(Qt.Key_Return) },
        { wait: 500, go: () => shell.check("log out asks ShellState on the same monitor", shell.asked("act askSessionAction logout DP-1")) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 150, go: () => { for (let i = 0; i < 3; i++) input.keyClick(Qt.Key_Right); } },
        { wait: 150, go: () => input.keyClick(Qt.Key_Return) },
        { wait: 500, go: () => shell.check("restart asks ShellState", shell.asked("act askSessionAction reboot DP-1")) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 150, go: () => { for (let i = 0; i < 4; i++) input.keyClick(Qt.Key_Right); } },
        { wait: 150, go: () => input.keyClick(Qt.Key_Return) },
        { wait: 500, go: () => shell.check("shut down asks ShellState", shell.asked("act askSessionAction shutdown DP-1")) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 700, go: () => input.mouseClick(sheet, 3, 3) },
        { wait: 300, go: () => shell.check("a click outside closes it and runs nothing", power.stateDump().open === false
                && Act.entries.length === 5) },
        { wait: 200, go: () => power.show("DP-1") },
        { wait: 300, go: () => shell.shot("power") },
        { wait: 300, go: () => power.hide() },
        { wait: 300, go: () => { console.log("E2E done", shell.failures); Qt.quit(); } }
    ]

    Timer {
        id: clock
        property int at: 0
        onTriggered: {
            const st = shell.steps[clock.at];
            clock.at++;
            st.go();
            if (clock.at < shell.steps.length) {
                clock.interval = shell.steps[clock.at].wait;
                clock.restart();
            }
        }
    }
    Component.onCompleted: {
        clock.interval = shell.steps[0].wait;
        clock.start();
    }
}
