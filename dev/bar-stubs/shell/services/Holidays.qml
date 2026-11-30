pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property var byDate: ({
        "2026-11-02": [{ name: "Finados" }], "2026-11-15": [{ name: "Proclamação da República" }],
        "2026-11-20": [{ name: "Consciência Negra" }], "2026-12-25": [{ name: "Natal" }]
    })
    function configure(region, years) {}
}
