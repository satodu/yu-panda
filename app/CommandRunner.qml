import QtQuick
import Quickshell.Io

// Runs one command at a time from an argument array (no shell) and reports the
// result as a message ready to show.
Item {
    id: root

    readonly property bool busy: process.running

    signal done(bool ok, string message)

    property bool waiting: false
    property string successMessage: ""
    property string commandText: ""

    function run(command, success) {
        if (process.running)
            return;
        root.successMessage = success;
        root.commandText = command.join(" ");
        root.waiting = true;
        process.command = command;
        process.running = true;
    }

    // A program that cannot be started stops running without ever exiting.
    function checkStarted() {
        if (!root.waiting || process.running)
            return;
        root.waiting = false;
        root.done(false, "Não foi possível iniciar “" + root.commandText + "”. Verifique se o programa está instalado.");
    }

    Process {
        id: process
        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }
        onExited: (exitCode, exitStatus) => {
            root.waiting = false;
            if (exitCode === 0 && exitStatus === 0) {
                root.done(true, root.successMessage);
                return;
            }
            const detail = (errors.text.trim() || output.text.trim());
            root.done(false, "Erro em “" + root.commandText + "” (código " + exitCode + ")"
                      + (detail ? ": " + detail : "."));
        }
        onRunningChanged: if (!running) Qt.callLater(root.checkStarted)
    }
}
