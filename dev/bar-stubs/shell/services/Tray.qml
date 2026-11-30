pragma Singleton
import QtQuick
import Quickshell

// A stand-in for Ryoku's tray: three apps, one asking for attention.
Singleton {
    id: root
    function app(n, extra) {
        return Object.assign({ service: ":1." + n + "/StatusNotifierItem", id: "app" + n, title: "App " + n,
            status: "Active", iconPath: "", iconName: "", itemIsMenu: false,
            menu: { id: 0, children: [
                { id: 1, label: "_Open", enabled: true, visible: true },
                { id: 2, type: "separator", visible: true },
                { id: 3, label: "Servers", enabled: true, visible: true,
                    children: [{ id: 4, label: "Brazil", enabled: true, visible: true, toggleType: "radio", toggleState: 1 }] },
                { id: 5, label: "Hidden", visible: false },
                { id: 6, label: "Start at login", enabled: true, visible: true, toggleType: "checkmark" },
                { id: 7, label: "Version 1", enabled: false, visible: true }
            ] } }, extra || ({}));
    }
    property var items: [root.app(1, { tooltip: { title: "Syncing", description: "3 files" } }), root.app(2),
        root.app(3, { id: "chat_status_icon_1", title: "", menu: null })]
    function activate(service) { Act.note("act tray activate", service); }
    function contextMenu(service) { Act.note("act tray context", service); }
    function scroll(service, delta) { Act.note("act tray scroll", service, delta); }
    function aboutToShow(service) { Act.note("act tray aboutToShow", service); }
    function menuEvent(service, id) { Act.note("act tray menu", service, id); }
}
