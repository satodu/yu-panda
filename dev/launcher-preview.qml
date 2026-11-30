import QtQuick
import Quickshell
import Quickshell.Io
import Ryoku.Ui.Singletons
import "launcher"
import "launcher/styles"
import "launcher/lib/strings.js" as Strings

// Driven by dev/launcher-preview.sh: one launcher screen, grabbed to a file.
ShellRoot {
    id: shell

    readonly property string wantedStyle: Quickshell.env("YU_STYLE") || "oriental-brutalismo"
    readonly property string scheme: Quickshell.env("YU_SCHEME") || ""
    readonly property string image: Quickshell.env("YU_IMAGE") || ""

    FileView { id: palette; path: shell.scheme; blockLoading: true; printErrors: false }

    // "1080x1920" draws a monitor that stands upright
    readonly property var screenSize: (Quickshell.env("YU_SIZE") || "1920x1080").split("x").map(Number)

    FloatingWindow {
        implicitWidth: shell.screenSize[0]
        implicitHeight: shell.screenSize[1]

        Item {
            id: canvas
            width: shell.screenSize[0]
            height: shell.screenSize[1]

            Prefs { id: appPrefs }
            Look { id: appLook; catalog: Strings.CATALOG }
            Session { id: appSession; prefs: appPrefs }

            Loader { id: holder; anchors.fill: parent }
            Component {
                id: stage
                Stage { look: appLook; prefs: appPrefs; session: appSession; live: true }
            }
        }

        StyleLoader { id: styles }

        Timer {
            interval: 600
            running: true
            onTriggered: {
                if (shell.scheme) {
                    // "mOnSurface" in a scheme file is the role "onSurface"
                    const read = JSON.parse(palette.text()).dark;
                    const roles = {};
                    for (const key in read)
                        if (typeof read[key] === "string")
                            roles[key.charAt(1).toLowerCase() + key.slice(2)] = read[key];
                    Tokens.namedScheme = roles;
                }
                if (Quickshell.env("YU_LANG"))
                    I18n.configLang = Quickshell.env("YU_LANG");
                appLook.style = styles.byId(shell.wantedStyle);
                appPrefs.styleId = shell.wantedStyle;
                appPrefs.value = Object.assign({}, appPrefs.value,
                    { mode: Quickshell.env("YU_MODE") || "centered", image: shell.image,
                      iconSize: Quickshell.env("YU_ICONS") || "medium" });
                holder.sourceComponent = stage;
                appSession.query = Quickshell.env("YU_QUERY") || "";
            }
        }
        Timer {
            interval: Number(Quickshell.env("YU_AT") || 4000)
            running: true
            onTriggered: canvas.grabToImage(result => {
                result.saveToFile(Quickshell.env("YU_OUT"));
                Qt.quit();
            })
        }
    }
}
