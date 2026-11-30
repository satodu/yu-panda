pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    component Device: QtObject {
        property string address
        property string name
        property bool connected: false
        property bool paired: true
        property bool bonded: false
        property int level: -1
        property string icon: ""
        function connect() { Act.note("act btConnect", name); }
        function disconnect() { Act.note("act btDisconnect", name); }
    }
    property bool available: true
    property bool enabled: true
    property bool scanning: false
    property var adapter: null
    property list<Device> list: [
        Device { address: "00:00:00:00:00:01"; name: "WH-1000XM5"; connected: true; level: 82 },
        Device { address: "00:00:00:00:00:02"; name: "Teclado K380" },
        Device { address: "00:00:00:00:00:03"; name: "Controle sem fio" }
    ]
    property var devices: Array.from(root.list)
    function setEnabled(on) { Act.note("act bluetooth", on); root.enabled = on; }
}
