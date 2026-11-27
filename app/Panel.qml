import QtQuick
import QtQuick.Layouts
import Ryoku.Ui as Ui
import Ryoku.Ui.Singletons
import "styles"

// Window content. The theme is changed only from a click here: nothing watches
// it or applies it again, so a theme chosen later in Ryoku stays.
Item {
    id: root

    // Ryoku's theme id for "colours follow the wallpaper".
    readonly property string wallpaperTheme: "Wallpaper"
    readonly property string schemePrefix: "yu-"

    property string message: ""
    property bool failed: false

    implicitHeight: column.implicitHeight + 2 * Tokens.s5

    function report(ok, text) {
        root.failed = !ok;
        root.message = text;
    }

    function chooseStyle(id) {
        if (themeRunner.busy)
            return;
        YuStyle.setStyle(id);
        root.report(true, "");
        if (settings.useStyleColors) {
            const scheme = root.schemePrefix + id;
            themeRunner.run(["ryoku-shell", "theme", scheme], "Esquema de cores aplicado: " + scheme);
        }
    }

    function restoreWallpaperColors() {
        root.report(true, "");
        themeRunner.run(["ryoku-shell", "theme", root.wallpaperTheme], "O tema voltou às cores do papel de parede.");
    }

    function sendTestNotification() {
        root.report(true, "");
        notifyRunner.run(["notify-send", "-a", "Yu Panda", "Notificação de teste", "Estilo atual: " + YuStyle.current.name], "Notificação enviada.");
    }

    StyleLoader { id: styles }

    AppSettings {
        id: settings
        onSaveError: root.report(false, "Não foi possível salvar " + settings.path + ".")
    }

    DockSettings {
        id: dockSettings
        onSaveError: root.report(false, "Não foi possível salvar " + dockSettings.path + ".")
    }

    CommandRunner {
        id: themeRunner
        onDone: (ok, text) => root.report(ok, text)
    }

    CommandRunner {
        id: notifyRunner
        onDone: (ok, text) => root.report(ok, text)
    }

    component Label: Text {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        color: Tokens.ink
        font.family: Tokens.ui
        font.pixelSize: Tokens.fBody
    }

    ColumnLayout {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.s5
        spacing: Tokens.s3

        Label {
            text: "Estilo do Yu Panda"
            font.pixelSize: Tokens.fRow
            font.weight: Font.DemiBold
        }

        Label {
            text: "Atual: " + YuStyle.current.name
            color: Tokens.inkDim
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.s2

            Repeater {
                model: styles.ids

                Ui.Btn {
                    required property string modelData

                    Layout.fillWidth: true
                    // Share the row by label length so no name is cut.
                    Layout.preferredWidth: implicitWidth
                    activeFocusOnTab: true
                    text: styles.byId(modelData).name
                    primary: YuStyle.currentId === modelData
                    armed: !themeRunner.busy
                    onAct: root.chooseStyle(modelData)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.s3
            spacing: Tokens.s3

            Label { text: "Usar as cores do estilo" }

            Ui.Sw {
                on: settings.useStyleColors
                onToggled: value => settings.setUseStyleColors(value)
            }
        }

        Label {
            text: settings.useStyleColors
                  ? "Ligado: ao clicar em um estilo, o esquema de cores dele é aplicado no Ryoku."
                  : "Desligado: escolher um estilo não muda o tema do Ryoku."
            color: Tokens.inkDim
            font.pixelSize: Tokens.fSmall
        }

        Ui.Btn {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.s3
            activeFocusOnTab: true
            text: "Voltar às cores do papel de parede (padrão do Ryoku)"
            armed: !themeRunner.busy
            onAct: root.restoreWallpaperColors()
        }

        Ui.Btn {
            Layout.fillWidth: true
            activeFocusOnTab: true
            text: "Notificação de teste"
            armed: !notifyRunner.busy
            onAct: root.sendTestNotification()
        }

        Label {
            Layout.topMargin: Tokens.s4
            text: "Dock"
            font.pixelSize: Tokens.fRow
            font.weight: Font.DemiBold
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.s3

            Label { text: "Dock flutuante" }

            Ui.Sw {
                on: dockSettings.floating
                onToggled: value => {
                    root.report(true, "");
                    dockSettings.set("floating", value);
                }
            }
        }

        Label {
            text: dockSettings.floating
                  ? "Ligado: a Yu Dock fica solta, afastada da borda da tela."
                  : "Desligado: a Yu Dock fica encostada na borda da tela."
            color: Tokens.inkDim
            font.pixelSize: Tokens.fSmall
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.s3
            spacing: Tokens.s3

            Label { text: "Mostrar música" }

            Ui.Sw {
                on: dockSettings.media
                onToggled: value => {
                    root.report(true, "");
                    dockSettings.set("media", value);
                }
            }
        }

        Label {
            text: dockSettings.media
                  ? "Ligado: a música em reprodução aparece numa pílula ao lado da Yu Dock."
                  : "Desligado: a Yu Dock mostra só os aplicativos."
            color: Tokens.inkDim
            font.pixelSize: Tokens.fSmall
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.s3
            spacing: Tokens.s3

            Label { text: "Decorações laterais" }

            Ui.Sw {
                on: dockSettings.decor
                onToggled: value => {
                    root.report(true, "");
                    dockSettings.set("decor", value);
                }
            }
        }

        Label {
            text: dockSettings.decor
                  ? "Ligado: a Yu Dock mostra as decorações do estilo nas pontas."
                  : "Desligado: a Yu Dock fica limpa nas pontas."
            color: Tokens.inkDim
            font.pixelSize: Tokens.fSmall
        }

        // Status line. Keeps its height when empty so the window does not jump.
        Label {
            Layout.minimumHeight: 3 * Tokens.fSmall + Tokens.s3
            text: root.message
            textFormat: Text.PlainText
            color: root.failed ? Tokens.alert : Tokens.inkDim
            font.pixelSize: Tokens.fSmall
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }
}
