pragma Singleton
import QtQuick
import Quickshell

// Never the real service: it would start a notification server.
Singleton {
    id: root
    readonly property real at: new Date(2026, 10, 27, 21, 40).getTime()
    property var history: [
        { id: 1, appName: "Discord", summary: "Mensagem em #geral", body: "", appIcon: "", image: "" },
        { id: 2, appName: "Thunderbird", summary: "Fatura disponível", body: "", appIcon: "", image: "" },
        { id: 3, appName: "Ryotunes", summary: "Download concluído", body: "", appIcon: "", image: "" }
    ]
    property var arrivalMs: ({ 1: root.at - 5000, 2: root.at - 720000, 3: root.at - 3600000 })
    function dismiss(n) {
        if (!n)
            return;
        Act.note("act dismiss", n.id);
        root.history = root.history.filter(x => x.id !== n.id);
    }
    function clearAll() {
        Act.note("act clearAll");
        root.history = [];
    }
}
