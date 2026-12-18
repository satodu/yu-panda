import QtQuick
import "oriental-brutalismo" as Oriental
import "galdr" as Galdr
import "shizuka" as Shizuka
import "adwaita" as Adwaita

// Holds the four style objects and resolves an id to one of them.
// Unknown, empty or non-string ids resolve to the default style.
QtObject {
    id: root

    readonly property string defaultId: "oriental-brutalismo"
    readonly property var ids: ["oriental-brutalismo", "galdr", "shizuka", "adwaita"]

    readonly property Oriental.Style orientalBrutalismo: Oriental.Style {}
    readonly property Galdr.Style galdr: Galdr.Style {}
    readonly property Shizuka.Style shizuka: Shizuka.Style {}
    readonly property Adwaita.Style adwaita: Adwaita.Style {}

    function isKnown(id) {
        return typeof id === "string" && ids.indexOf(id) >= 0;
    }

    function byId(id) {
        if (id === "galdr") return galdr;
        if (id === "shizuka") return shizuka;
        if (id === "adwaita") return adwaita;
        return orientalBrutalismo;
    }
}
